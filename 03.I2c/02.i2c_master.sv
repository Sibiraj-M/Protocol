module i2c_master #(
  parameter SYS_CLK_FREQ = 50_000_000, // 50 MHz default system clock
  parameter I2C_BUS_FREQ = 400_000     // 400 kHz Fast-mode I2C
)(
  input  wire       clk,        
  input  wire       rst_n,      
  input  wire       start,      
  input  wire       rw,         
  input  wire [6:0] addr_in,    
  input  wire [7:0] data_in,    
  output reg  [7:0] data_out,   
  output reg        ready,      
  output reg        ack_err,    
  output reg        scl,        
  inout  wire       sda         
);


  localparam IDLE        = 4'd0;
  localparam start_state = 4'd1;
  localparam address     = 4'd2;
  localparam ack1        = 4'd3;
  localparam write       = 4'd4;
  localparam read        = 4'd5;
  localparam ack2        = 4'd6;
  localparam stop        = 4'd7;

  reg [3:0] state;
  reg [2:0] bit_cnt;         
  reg [7:0] shift_reg;       
  reg       sda_out;         
  reg       sda_oe;          
  reg [1:0] phase_cnt; 


  reg sda_sync_0;
  reg sda_sync_1; 

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      sda_sync_0 <= 1'b1;
      sda_sync_1 <= 1'b1;
    end 
    else 
      begin
        sda_sync_0 <= sda;
        sda_sync_1 <= sda_sync_0;
      end
  end


  localparam CLK_DIV = SYS_CLK_FREQ / (I2C_BUS_FREQ * 4);
  reg [$clog2(CLK_DIV)-1:0] clk_cnt;

  wire quarter_tick = (32'(clk_cnt) == CLK_DIV - 1);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)                 clk_cnt <= 0;
    else if (state == IDLE)     clk_cnt <= 0;
    else if (quarter_tick)      clk_cnt <= 0;
    else                        clk_cnt <= clk_cnt + 1;
  end

  assign sda = (sda_oe) ? sda_out : 1'bZ;


  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state     <= IDLE;
      phase_cnt <= 0;
      scl       <= 1'b1;
      sda_out   <= 1'b1;
      sda_oe    <= 1'b1;
      bit_cnt   <= 3'd7;
      ready     <= 1'b1;
      ack_err   <= 1'b0;
      shift_reg <= 8'h00;
      data_out  <= 8'h00;
    end 
    else 
      begin
        case (state)
          IDLE:
            begin
              ready   <= 1'b1;
              scl     <= 1'b1;
              sda_out <= 1'b1;
              sda_oe  <= 1'b1;
              bit_cnt <= 3'd7;
              if (start)
                begin
                  state     <= start_state;
                  ready     <= 1'b0;
                  ack_err   <= 1'b0; // Reset error flag at launch
                  phase_cnt <= 0;
                  shift_reg <= {addr_in, rw}; 
                end
            end

          start_state: 
            begin
              if (quarter_tick)
                begin
                  if (phase_cnt == 2'd0)
                    begin
                      sda_out   <= 1'b0; 
                      phase_cnt <= phase_cnt + 1;
                    end 
                  else if (phase_cnt == 2'd1) 
                    begin
                      scl       <= 1'b0; 
                      phase_cnt <= 0;
                      state     <= address;
                    end
                end
            end

          address: 
            begin
              if (quarter_tick) 
                begin
                  case (phase_cnt)
                    2'd0:
                      begin
                        sda_out   <= shift_reg[bit_cnt];
                        sda_oe    <= 1'b1;
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd1: 
                      begin
                        scl       <= 1'b1; 
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd2: phase_cnt <= phase_cnt + 1;
                    2'd3: 
                      begin
                        scl       <= 1'b0; 
                        phase_cnt <= 0;
                        if 
                          (bit_cnt == 0) state <= ack1;
                        else 
                          bit_cnt <= bit_cnt - 1;
                      end
                  endcase
                end
            end

          ack1:
            begin
              if (quarter_tick) 
                begin
                  case (phase_cnt)
                    2'd0:
                      begin
                        sda_oe    <= 1'b0; // Release data bus to input
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd1:
                      begin
                        scl       <= 1'b1;
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd2:
                      begin
                        if (sda_sync_1 == 1'b1) begin
                          ack_err <= 1'b1; // Slave missed/ignored address
                        end
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd3:
                      begin
                        scl       <= 1'b0;
                        phase_cnt <= 0;
                        bit_cnt   <= 3'd7;
                        if (rw) 
                          begin
                            state <= read;
                          end
                        else
                          begin
                            state     <= write;
                            shift_reg <= data_in; 
                          end
                      end
                  endcase
                end
            end

          write: 
            begin
              if (quarter_tick) 
                begin
                  case (phase_cnt)
                    2'd0: 
                      begin
                        sda_out   <= shift_reg[bit_cnt];
                        sda_oe    <= 1'b1;
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd1: 
                      begin
                        scl       <= 1'b1;
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd2: phase_cnt <= phase_cnt + 1;
                    2'd3: 
                      begin
                        scl       <= 1'b0;
                        phase_cnt <= 0;
                        if 
                          (bit_cnt == 0) state <= ack2;
                        else 
                          bit_cnt <= bit_cnt - 1;
                      end
                  endcase
                end
            end

          read: 
            begin
              if (quarter_tick) 
                begin
                  case (phase_cnt)
                    2'd0: 
                      begin
                        sda_oe    <= 1'b0; 
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd1:
                      begin
                        scl       <= 1'b1;
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd2:
                      begin
                        data_out[bit_cnt] <= sda_sync_1; // Read structural synchronized value
                        phase_cnt         <= phase_cnt + 1;
                      end
                    2'd3:
                      begin
                        scl       <= 1'b0;
                        phase_cnt <= 0;
                        if 
                          (bit_cnt == 0) state <= ack2;
                        else 
                          bit_cnt <= bit_cnt - 1;
                      end
                  endcase
                end
            end

          ack2: 
            begin
              if (quarter_tick) 
                begin
                  case (phase_cnt)
                    2'd0:
                      begin
                        if (rw) 
                          begin
                            sda_out <= 1'b1; // Send Master NACK after reading final byte
                            sda_oe  <= 1'b1;
                          end 
                        else 
                          begin
                            sda_oe  <= 1'b0; // Setup to monitor final Slave write ACK
                          end
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd1: 
                      begin
                        scl       <= 1'b1;
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd2:
                      begin
                        if (!rw && (sda_sync_1 == 1'b1)) begin
                          ack_err <= 1'b1; // Slave rejected payload data byte
                        end
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd3:  
                      begin
                        scl       <= 1'b0;
                        phase_cnt <= 0;
                        state     <= stop;
                      end
                  endcase
                end
            end

          stop: 
            begin
              if (quarter_tick) 
                begin
                  case (phase_cnt)
                    2'd0:
                      begin
                        sda_out   <= 1'b0;
                        sda_oe    <= 1'b1;
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd1:
                      begin
                        scl       <= 1'b1; 
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd2: 
                      begin
                        sda_out   <= 1'b1; // Positive execution edge for I2C Stop Condition
                        phase_cnt <= phase_cnt + 1;
                      end
                    2'd3: 
                      begin
                        phase_cnt <= 0;
                        state     <= IDLE; 
                      end
                  endcase
                end
            end

          default: 
            state <= IDLE;
        endcase
      end
  end

endmodule
