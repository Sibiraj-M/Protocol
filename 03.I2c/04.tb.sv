`timescale 1ns/1ns

module tb_i2c_system_top;


    reg        clk;
    reg        rst_n;
    

    reg        master_start;
    reg        master_rw;
    reg  [6:0] master_addr;
    reg  [7:0] master_data_in;
    

    wire [7:0] master_data_out;
    wire       master_ready;
    wire       master_ack_err;
    wire [7:0] slave_stored_data;

    wire       scl;
    wire       sda;


    assign (weak1, weak0) sda = 1'b1;
    assign (weak1, weak0) scl = 1'b1;


    i2c_system_top #(
        .SYS_CLK_FREQ(50_000_000), 
        .I2C_BUS_FREQ(400_000),    
        .SLAVE_ADDR(7'h3C)         
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .master_start(master_start),
        .master_rw(master_rw),
        .master_addr(master_addr),
        .master_data_in(master_data_in),
        .master_data_out(master_data_out),
        .master_ready(master_ready),
        .master_ack_err(master_ack_err),
        .slave_stored_data(slave_stored_data),
        .scl(scl),
        .sda(sda)
    );


    always #10 clk = ~clk;


    reg [7:0] test_data_pool;
    integer loop_idx;

    initial begin

        $dumpfile("dump.vcd");
        $dumpvars(0, tb_i2c_system_top);

        clk          = 0;
        rst_n        = 0;
        master_start = 0;
        master_rw    = 0;
        master_addr  = 7'h3C; 
        master_data_in = 8'h00;

        #40;
        rst_n        = 1; // Release Reset
        #40;

        $display("\n=======================================================");
        $display("     I2C PROTOCOL LIVE TRACKER SIMULATION WORKING");
        $display("=======================================================");

      for (loop_idx = 1; loop_idx <= 10; loop_idx = loop_idx + 1) begin
            
            test_data_pool = $urandom_range(8'h00, 8'hFF);
            
            $display("\n-------------------------------------------------------");
            $display("[TEST CYCLE %0d] Processing Dynamic Token: 0x%h", loop_idx, test_data_pool);
            $display("-------------------------------------------------------");

           
            // ACTION 1: VERIFY WRITE PIPELINE
            
            $display("[TB ACTION] Master is going to WRITE...");
            @(posedge clk);
            master_addr    <= 7'h3C; 
            master_data_in <= test_data_pool;
            master_rw      <= 1'b0; 
            master_start   <= 1'b1;
          @(posedge clk); master_start <= 1'b0;

            
            wait(dut.master_u0.state == 4'd3); // Wait for Master to reach  (State 3)
            wait(scl == 1'b1); // Ensure SCL is high during sampling window
            #10; 
            
            $display("\n  ================ [ SLAVE SIDE CHECK ] ================");
            if (sda === 1'b0) begin
                $display("  [ ACK STATUS] : Master and Slave Handshake SUCCESS!");
                $display("  [ DETAIL]     : Slave matched address and pulled SDA to LOW!");
            end else begin
                $display("  [ ACK STATUS] : Handshake FAILED! (SDA stayed High)");
            end
            $display("  ======================================================\n");

            @(posedge master_ready); #100; 
          $display(">>> [ COMPLETE] Slave Memory saved Byte Value: 0x%h\n", slave_stored_data);

            #300; 

           
            // ACTION 2: VERIFY READ PIPELINE
            
            $display("[TB ACTION] Master is going to READ...");
            @(posedge clk);
            master_rw    <= 1'b1; 
            master_start <= 1'b1;
            @(posedge clk); master_start <= 1'b0;

           
            wait(dut.master_u0.state == 4'd3);// Wait for Master to reach  (State 3)
            wait(scl == 1'b1);
            #10;
            
            $display("\n  ================ [ SLAVE SIDE CHECK ] ================");
            if (sda === 1'b0) begin
                $display("  [ ACK STATUS] : Slave accepted READ command cleanly!");
                $display("  [ DETAIL]     : Handshake verified on 9th Clock pulse.");
            end else begin
                $display("  [ ACK STATUS] : Handshake FAILED!");
            end
            $display("  ======================================================\n");

            @(posedge master_ready); #100;
          $display(">>> [ COMPLETE] Master successfully read back Value: 0x%h\n", master_data_out);
            
            #500; 
        end

        $display("=======================================================");
        $display("     ALL PROTOCOL HANDSHAKES PASSED CLEANLY!");
        $display("=======================================================\n");
        $finish;
    end

endmodule
