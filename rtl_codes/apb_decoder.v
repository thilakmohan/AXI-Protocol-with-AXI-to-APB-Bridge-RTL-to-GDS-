
`timescale 1ns/1ps

module apb_decoder (
    input  wire [31:0] paddr,
    input  wire        psel,

    output reg         psel_uart,
    output reg         psel_spi,
    output reg         psel_i2c,
    output reg         psel_gpio,
    output reg         psel_timer,
    output reg         psel_pwm,

    output reg         decode_error
);

    always @(*) begin
        // Default: no peripheral selected
        psel_uart   = 1'b0;
        psel_spi    = 1'b0;
        psel_i2c    = 1'b0;
        psel_gpio   = 1'b0;
        psel_timer  = 1'b0;
        psel_pwm    = 1'b0;
        decode_error = 1'b0;

        // Decode only during an active APB selection
        if (psel) begin
            case (paddr[19:16])

                4'h0: begin
                    if (paddr[31:20] == 12'h000)
                        psel_uart = 1'b1;
                    else
                        decode_error = 1'b1;
                end

                4'h1: begin
                    if (paddr[31:20] == 12'h000)
                        psel_spi = 1'b1;
                    else
                        decode_error = 1'b1;
                end

                4'h2: begin
                    if (paddr[31:20] == 12'h000)
                        psel_i2c = 1'b1;
                    else
                        decode_error = 1'b1;
                end

                4'h3: begin
                    if (paddr[31:20] == 12'h000)
                        psel_gpio = 1'b1;
                    else
                        decode_error = 1'b1;
                end

                4'h4: begin
                    if (paddr[31:20] == 12'h000)
                        psel_timer = 1'b1;
                    else
                        decode_error = 1'b1;
                end

                4'h5: begin
                    if (paddr[31:20] == 12'h000)
                        psel_pwm = 1'b1;
                    else
                        decode_error = 1'b1;
                end

                default: begin
                    decode_error = 1'b1;
                end

            endcase
        end
    end

endmodule
