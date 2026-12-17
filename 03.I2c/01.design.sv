`timescale 1ns/1ns
`include "02.i2c_master.sv"
`include "03.i2c_slave.sv"
//`include "clk_divider.sv"
module i2c_system_top #(
    parameter SYS_CLK_FREQ = 50_000_000,
    parameter I2C_BUS_FREQ = 400_000,
  parameter [6:0] SLAVE_ADDR = 7'h5C
)(
    input  wire       clk,           // System Clock
    input  wire       rst_n,         // Global Reset
    
    input  wire       master_start,  
    input  wire       master_rw,     
    input  wire [6:0] master_addr,   
    input  wire [7:0] master_data_in,
    output wire [7:0] master_data_out,
    output wire       master_ready,  
    output wire       master_ack_err,
    
   
    output wire [7:0] slave_stored_data,

    inout  wire       scl,           
    inout  wire       sda            
);

    // 1. Instantiate the Master
    i2c_master #(
        .SYS_CLK_FREQ(SYS_CLK_FREQ),
        .I2C_BUS_FREQ(I2C_BUS_FREQ)
    ) master_u0 (
        .clk(clk),
        .rst_n(rst_n),
        .start(master_start),
        .rw(master_rw),
        .addr_in(master_addr),
        .data_in(master_data_in),
        .data_out(master_data_out),
        .ready(master_ready),
        .ack_err(master_ack_err),
        .scl(scl),
        .sda(sda)
    );

    i2c_slave #(
        .SLAVE_ADDRESS(SLAVE_ADDR)
    ) slave_u0 (
        .clk(clk),
        .rst_n(rst_n),
        .scl(scl),
        .sda(sda),
        .storage_reg(slave_stored_data)
    );

endmodule
