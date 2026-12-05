
`timescale 1ns/1ps

module test_apb_decoder;

    reg [31:0] paddr;
    reg psel;

    wire psel_uart;
    wire psel_spi;
    wire psel_i2c;
    wire psel_gpio;
    wire psel_timer;
    wire psel_pwm;
    wire decode_error;

    reg [5:0] actual_select;
    integer errors;

    apb_decoder dut (
        .paddr(paddr),
        .psel(psel),
        .psel_uart(psel_uart),
        .psel_spi(psel_spi),
        .psel_i2c(psel_i2c),
        .psel_gpio(psel_gpio),
        .psel_timer(psel_timer),
        .psel_pwm(psel_pwm),
        .decode_error(decode_error)
    );

    task check_address;
        input [31:0] address;
        input [5:0] expected_select;
        input expected_error;

        begin
            paddr = address;
            psel = 1'b1;
            #10;

            actual_select = {
                psel_pwm, psel_timer, psel_gpio,
                psel_i2c, psel_spi, psel_uart
            };

            if ((actual_select !== expected_select) ||
                (decode_error !== expected_error)) begin
                $display("FAIL: ADDR=%h SELECT=%b ERROR=%b",
                         address, actual_select, decode_error);
                $display("      EXPECTED SELECT=%b ERROR=%b",
                         expected_select, expected_error);
                errors = errors + 1;
            end
            else begin
                $display("PASS: ADDR=%h SELECT=%b ERROR=%b",
                         address, actual_select, decode_error);
            end
        end
    endtask

    initial begin
        errors = 0;
        paddr = 32'h00000000;
        psel = 1'b0;
        actual_select = 6'b000000;

        $display("====================================");
        $display("          APB DECODER TEST");
        $display("====================================");

        // UART
        check_address(32'h00000000, 6'b000001, 1'b0);
        check_address(32'h0000FFFF, 6'b000001, 1'b0);

        // SPI
        check_address(32'h00010000, 6'b000010, 1'b0);
        check_address(32'h0001FFFF, 6'b000010, 1'b0);

        // I2C
        check_address(32'h00020000, 6'b000100, 1'b0);
        check_address(32'h0002FFFF, 6'b000100, 1'b0);

        // GPIO
        check_address(32'h00030000, 6'b001000, 1'b0);
        check_address(32'h0003FFFF, 6'b001000, 1'b0);

        // TIMER
        check_address(32'h00040000, 6'b010000, 1'b0);
        check_address(32'h0004FFFF, 6'b010000, 1'b0);

        // PWM
        check_address(32'h00050000, 6'b100000, 1'b0);
        check_address(32'h0005FFFF, 6'b100000, 1'b0);

        // Invalid addresses
        check_address(32'h00060000, 6'b000000, 1'b1);
        check_address(32'h10000000, 6'b000000, 1'b1);

        // PSEL low must disable all peripheral selects
        paddr = 32'h00000020;
        psel = 1'b0;
        #10;

        actual_select = {
            psel_pwm, psel_timer, psel_gpio,
            psel_i2c, psel_spi, psel_uart
        };

        if ((actual_select !== 6'b000000) ||
            (decode_error !== 1'b0)) begin
            $display("FAIL: PSEL=0 should select no peripheral");
            errors = errors + 1;
        end
        else begin
            $display("PASS: PSEL=0 selects no peripheral");
        end

        $display("====================================");

        if (errors == 0)
            $display("ALL APB DECODER TESTS PASSED");
        else
            $display("APB DECODER TEST FAILED: %0d errors", errors);

        $display("====================================");
        $finish;
    end

endmodule
