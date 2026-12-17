`timescale 1ns/1ns

module tb_i2c_system_top;
    initial #2000000 $fatal(1, "I2C timeout");

    // Global Testbench Stimulus Signals
    reg        clk;
    reg        rst_n;
    
    // Master Fabric Side Controls
    reg        m_start;
    reg        m_rw;
    reg   [6:0] m_addr;
    reg   [7:0] m_data_in;
    
    // System Monitored Outputs
    wire [7:0] m_data_out;
    wire       m_ready;
    wire       m_ack_err;
    wire [7:0] s_stored_data;

    // Shared External Physical Bus Lines
    wire       scl;
    wire       sda;

    // Crucial I2C Open-Drain Pull-up Emulation
    assign (weak1, weak0) sda = 1'b1;
    assign (weak1, weak0) scl = 1'b1;

    // Instantiate your system top module
    i2c_system_top #(
        .SYS_CLK_FREQ(50_000_000), 
        .I2C_BUS_FREQ(400_000),    
        .SLAVE_ADDR(7'h3C)         
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .master_start(m_start),
        .master_rw(m_rw),
        .master_addr(m_addr),
        .master_data_in(m_data_in),
        .master_data_out(m_data_out),
        .master_ready(m_ready),
        .master_ack_err(m_ack_err),
        .slave_stored_data(s_stored_data),
        .scl(scl),
        .sda(sda)
    );

    // Generate 50MHz Clock System
    always #10 clk = ~clk;

    // Verification & Tracker Variables
    reg [7:0] test_data_pool;
    integer i;
    
    // SUMMARY COUNTERS
    integer total_tests;
    integer total_passed;
    integer total_failed;

    initial begin
        // WAVEFORM GENERATION: Dumps the signals into dump.vcd
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_i2c_system_top);

        // Tracker Optimization Variables Initialize
        total_tests  = 0;
        total_passed = 0;
        total_failed = 0;

        clk          = 0;
        rst_n        = 0;
        m_start = 0;
        m_rw    = 0;
        m_addr  = 7'h3C; 
        m_data_in = 8'h00;

        #40;
        rst_n        = 1; // Release Reset
        #40;

        $display("\n=======================================================");
        $display("     I2C PROTOCOL LIVE TRACKER SIMULATION WORKING");
        $display("=======================================================");

        for (i = 1; i <= 5; i = i + 1) begin
            
            test_data_pool = 8'($urandom_range(255, 0));
            
            $display("\n-------------------------------------------------------");
            $display("[TEST CYCLE %0d] Processing Dynamic Token: 0x%h", i, test_data_pool);
            $display("-------------------------------------------------------");

            // =========================================================
            // ACTION 1: VERIFY WRITE PIPELINE
            // =========================================================
            total_tests = total_tests + 1; // Increment test cases
            $display("[TB ACTION] Master is going to WRITE...");
            @(negedge clk);
            m_addr    = 7'h3C; 
            m_data_in = test_data_pool;
            m_rw      = 1'b0; 
            m_start   = 1'b1;
            @(negedge clk); m_start = 1'b0;

            // Wait for Master to reach the internal ACK1 state (State 3)
            wait(dut.master_u0.state == 4'd3); 
            wait(scl == 1'b1); // Ensure SCL is high during sampling window
            #10; // Let SDA settle completely
            
            $display("\n  ================ [ SLAVE SIDE CHECK ] ================");
            if (sda === 1'b0) begin
                $display("  [ ACK STATUS] : Master and Slave Handshake SUCCESS!");
                $display("  [ DETAIL]     : Slave matched address and pulled SDA to LOW!");
                total_passed = total_passed + 1;
            end else begin
                $display("  [ ACK STATUS] : Handshake FAILED! (SDA stayed High)");
                total_failed = total_failed + 1;
            end
            $display("  =======================================================\n");

            @(posedge m_ready); #100; 
            if (m_ack_err !== 0 || s_stored_data !== test_data_pool) $fatal(1, "I2C write mismatch: expected %h, got %h", test_data_pool, s_stored_data);
            $display(">>> [ COMPLETE] Slave Memory saved Byte Value: 0x%h\n", s_stored_data);

            #300; 

            // =========================================================
            // ACTION 2: VERIFY READ PIPELINE
            // =========================================================
            total_tests = total_tests + 1; // Increment test cases
            $display("[ TB ACTION] Master is going to READ...");
            @(negedge clk);
            m_rw    = 1'b1; 
            m_start = 1'b1;
            @(negedge clk); m_start = 1'b0;

            // Wait for Master to reach the internal ACK1 state (State 3)
            wait(dut.master_u0.state == 4'd3);
            wait(scl == 1'b1);
            #10;
            
            $display("\n  ================ [ SLAVE SIDE CHECK ] ================");
            if (sda === 1'b0) begin
                $display("  [ ACK STATUS] : Slave accepted READ command cleanly!");
                $display("  [ DETAIL]     : Handshake verified on 9th Clock pulse.");
                total_passed = total_passed + 1;
            end else begin
                $display("  [ ACK STATUS] : Handshake FAILED!");
                total_failed = total_failed + 1;
            end
            $display("  =======================================================\n");

            @(posedge m_ready); #100;
            if (m_ack_err !== 0 || m_data_out !== test_data_pool) $fatal(1, "I2C read mismatch: expected %h, got %h", test_data_pool, m_data_out);
            $display(">>> [ COMPLETE] Master successfully read back Value: 0x%h\n", m_data_out);
            
            #500; 
        end

        // =========================================================
        // FINAL TRACKER REPORT SUMMARY
        // =========================================================
        $display("\n=======================================================");
        $display("               SIMULATION EXECUTION SUMMARY             ");
        $display("=======================================================");
        $display(" Total Actions Executed : %0d (5 Writes + 5 Reads)", total_tests);
        $display(" Total Passed Assertions: %0d", total_passed);
        $display(" Total Failed Handshakes: %0d", total_failed);
        $display("=======================================================");
        if (total_failed == 0) begin
            $display(" STATUS: ALL PROTOCOL HANDSHAKES PASSED CLEANLY! [SUCCESS]");
        end else begin
            $display(" STATUS: SIMULATION COMPLETED WITH PROTOCOL ERRORS! [FAIL]");
        end
        $display("=======================================================\n");
        
        if (total_passed != 10 || total_failed != 0) $fatal(1, "I2C handshake failure");
        $display("PASS: 5 I2C write/read pairs");
        $finish;
    end

endmodule
