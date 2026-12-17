module tb_Apb;
  
  parameter Data=32;
  parameter Addr=32;
  
  reg pclk;
  reg presetn;
  reg trans;
  reg read_write;
  reg [Addr-1:0] addr_in;
  reg [Data-1:0] data_in;
  
  wire [Data-1:0] pr_data;
  
  Top #(.Data(Data),.Addr(Addr)) dut(
    .pclk(pclk),
    .presetn(presetn),
    .trans(trans),
    .read_write(read_write),
    .addr_in(addr_in),
    .data_in(data_in),
    .pr_data(pr_data)
  );
  
  
  initial #10000 $fatal(1, "APB timeout");
  initial pclk = 0;
  always #5 pclk = ~pclk;
  initial begin
    $dumpfile("OP.vcd");
    $dumpvars;
    
    
    // Reset
    presetn = 0;
    trans = 0;
    read_write = 0;
    addr_in = 0;
    data_in = 0;
    #20 presetn = 1;
    
    
    // Write
    apb_write(32'hAA, 32'hBBBB);
    apb_write(32'hAB, 32'hCCCC);
    apb_write(32'hAC, 32'h1111);
    apb_write(32'hAD, 32'h2222);
    apb_write(32'hAE, 32'h3333);
    apb_write(32'hAF, 32'h4444);
    
    // Read
    apb_read(32'hAA, 32'hBBBB);
    apb_read(32'hAB, 32'hCCCC);
    apb_read(32'hAC, 32'h1111);
    apb_read(32'hAD, 32'h2222);
    apb_read(32'hAE, 32'h3333);
    apb_read(32'hAF, 32'h4444);
    $display("PASS: 6 APB readbacks");
    #30 $finish;
    end

    // APB write request
  task apb_write(input [Addr-1:0] addr, input [Data-1:0] data);
    begin
        @(negedge pclk);
        addr_in=addr;
        data_in=data;
        read_write=1;
        trans=1;

        @(negedge pclk);
        trans=0; 
      repeat(3) @(negedge pclk);
      $display("WRITE FUNC completed");
      $display("---WRITE--- Addr=%0h Data=%0h",addr,data);
    end
    endtask

  
  
    // APB read requeust
  task apb_read(input [Addr-1:0] addr, input [Data-1:0] expected);
    begin
    @(negedge pclk);
    addr_in = addr;
    read_write = 0;
    trans = 1;

    @(negedge pclk);
    trans = 0;

    repeat(3) @(negedge pclk);

    if (pr_data !== expected) $fatal(1, "Read %h: expected %h, got %h",addr,expected,pr_data);
    $display("---READ---  Addr=%0h Data=%0h", addr, pr_data);
    end
  endtask
endmodule
