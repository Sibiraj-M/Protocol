module i2c_slave #(
  parameter [6:0] SLAVE_ADDRESS = 7'h3C // Target address configured in our read test
)
  (
    input  wire       clk,       // Fast system clock (e.g., 50MHz) to sample I2C lines
    input  wire       rst_n,     // Active-low asynchronous reset
    input  wire       scl,       // I2C clock line from Master
    inout  wire       sda,       // I2C data line
    output reg  [7:0] storage_reg// Internal data register visible to top-level design
  );

  // Slave State Machine
  localparam S_IDLE      = 3'd0;
  localparam S_ADDR      = 3'd1;
  localparam S_ACK_ADDR  = 3'd2;
  localparam S_RX_DATA   = 3'd3;
  localparam S_ACK_DATA  = 3'd4;
  localparam S_TX_DATA   = 3'd5;
  localparam S_MATCH_ACK = 3'd6;

  localparam S_HOLD_ACK = 3'd7;
  reg [2:0] state;
  reg [2:0] bit_cnt;
  reg [7:0] rx_shift;
  reg [7:0] tx_shift;
  reg       rw_bit;

  reg       sda_out;
  reg       sda_oe;

  // Synchronizers to prevent metastability and isolate edge detection
  reg scl_r0, scl_r1;
  reg sda_r0, sda_r1;
  reg sda_r2; // Used specifically for START/STOP condition checks

  always @(posedge clk or negedge rst_n)
    begin
      if (!rst_n)
        begin
          scl_r0 <= 1'b1; scl_r1 <= 1'b1;
          sda_r0 <= 1'b1; sda_r1 <= 1'b1; sda_r2 <= 1'b1;
        end 
      else
        begin
          scl_r0 <= scl;    scl_r1 <= scl_r0;
          sda_r0 <= sda;    sda_r1 <= sda_r0; sda_r2 <= sda_r1;
        end
    end


  wire scl_posedge = (scl_r0 && !scl_r1);
  wire scl_negedge = (!scl_r0 && scl_r1);


  wire start_condition = (!sda_r1 && sda_r2) && scl_r1; // START condition: SDA goes low while SCL stays high
  wire stop_condition  = (sda_r1 && !sda_r2) && scl_r1; // STOP condition: SDA goes high while SCL stays high

  assign sda = (sda_oe) ? sda_out : 1'bZ;


  always @(posedge clk or negedge rst_n)
    begin
      if (!rst_n)
        begin
          state        <= S_IDLE;
          bit_cnt      <= 3'd7;
          rx_shift     <= 8'h00;
          tx_shift     <= 8'h00;
          rw_bit       <= 1'b0;
          sda_out      <= 1'b1;
          sda_oe       <= 1'b0;
          storage_reg  <= 8'h46; // Initialized to your successful test payload
        end 
      else if (start_condition) 
        begin
          state        <= S_ADDR;
          bit_cnt      <= 3'd7;
          sda_oe       <= 1'b0;  // Instantly release bus to listen
        end 
      else if (stop_condition) 
        begin
          state        <= S_IDLE;
          sda_oe       <= 1'b0;
        end 
      else 
        begin
          case (state)
            S_IDLE: 
              begin
                sda_oe  <= 1'b0;
                bit_cnt <= 3'd7;
              end

            S_ADDR: 
              begin
                if (scl_posedge)
                  begin
                    rx_shift[bit_cnt] <= sda_r1;
                    if (bit_cnt == 0) 
                      begin
                        state <= S_MATCH_ACK;
                      end
                    else 
                      begin
                        bit_cnt <= bit_cnt - 1;
                      end
                  end
              end

            S_MATCH_ACK: 
              begin 
                if (scl_negedge)
                  begin
                    if (rx_shift[7:1] == SLAVE_ADDRESS)
                      begin
                        rw_bit   <= rx_shift[0];
                        sda_out  <= 1'b0; // Pull SDA low to issue ACK
                        sda_oe   <= 1'b1;
                        state    <= S_ACK_ADDR;
                        bit_cnt  <= 3'd7;
                        tx_shift <= storage_reg; 
                      end 
                    else 
                      begin
                        state    <= S_IDLE; // Address didn't match, return to sleep
                      end
                  end
              end

            S_ACK_ADDR: 
              begin
                if (scl_negedge) 
                  begin
                    if (rw_bit)
                      begin // Master wants to READ data from us
                        sda_out <= tx_shift[7];
                        sda_oe  <= 1'b1;
                        state   <= S_TX_DATA;
                      end 
                    else 
                      begin // Master wants to WRITE data to us
                        sda_oe  <= 1'b0; 
                        state   <= S_RX_DATA;
                      end
                  end
              end

            S_RX_DATA:
              begin
                if (scl_posedge) 
                  begin
                    rx_shift[bit_cnt] <= sda_r1;
                    if (bit_cnt == 0) 
                      begin
                        state <= S_ACK_DATA;
                      end 
                    else 
                      begin
                        bit_cnt <= bit_cnt - 1;
                      end
                  end
              end

            S_ACK_DATA:
              begin
                if (scl_negedge) 
                  begin
                    sda_out     <= 1'b0;     // ACK the received data byte
                    sda_oe      <= 1'b1;
                    storage_reg <= rx_shift; // Commit byte to memory register
                    state       <= S_HOLD_ACK;
                  end
              end

            // Keep SDA low through the ninth SCL high period.
            S_HOLD_ACK: begin
              if (scl_negedge) begin
                sda_oe <= 1'b0;
                state  <= S_IDLE;
              end
            end

            S_TX_DATA: 
              begin
                if (scl_negedge) 
                  begin
                    if (bit_cnt == 0)
                      begin
                        sda_oe <= 1'b0;   // Release line to check for master ACK/NACK
                        state  <= S_IDLE; // Complete cycle transfer
                      end
                    else
                      begin
                        sda_out <= tx_shift[bit_cnt - 1];
                        bit_cnt <= bit_cnt - 1;
                      end
                  end
              end

            default: 
              state <= S_IDLE;
          endcase
        end
    end

endmodule
