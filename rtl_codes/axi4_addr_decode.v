`timescale 1ns/1ps
module axi4_addr_decode (
    input  wire [31:0] addr,
    output reg  [5:0]  slave_sel,
    output reg         decode_error);

    always @(*) 
        begin
            // Default: no peripheral selected
            slave_sel    = 6'b000000;
            decode_error = 1'b0;

            // All mapped addresses are within 0x00000000–0x0005FFFF
            if (addr[31:20] == 12'h000) 
            begin

                case (addr[19:16])

                    4'h0: slave_sel = 6'b000001; // UART
                    4'h1: slave_sel = 6'b000010; // SPI
                    4'h2: slave_sel = 6'b000100; // I2C
                    4'h3: slave_sel = 6'b001000; // GPIO
                    4'h4: slave_sel = 6'b010000; // TIMER
                    4'h5: slave_sel = 6'b100000; // PWM

                    default: decode_error = 1'b1;

                endcase

            end
            else begin
                decode_error = 1'b1;
            end
        end

endmodule
