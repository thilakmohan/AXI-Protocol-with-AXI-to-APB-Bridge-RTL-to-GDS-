`timescale 1ns/1ps

module test_apb_pwm;

reg         PCLK;
    reg         PRESETn;
    reg         PSEL;
    reg         PENABLE;
    reg         PWRITE;
    reg  [31:0] PADDR;
    reg  [31:0] PWDATA;
    reg  [3:0]  PSTRB;

wire [31:0] PRDATA;
    wire        PREADY;
    wire        PSLVERR;
    wire        pwm_out;

integer pass_count;
    integer fail_count;
    integer i;
    integer high_count;
    integer low_count;

    reg [31:0] read_data;

apb_pwm dut (
        .PCLK    (PCLK),
        .PRESETn (PRESETn),
        .PSEL    (PSEL),
        .PENABLE (PENABLE),
        .PWRITE  (PWRITE),
        .PADDR   (PADDR),
        .PWDATA  (PWDATA),
        .PSTRB   (PSTRB),
        .PRDATA  (PRDATA),
        .PREADY  (PREADY),
        .PSLVERR (PSLVERR),
        .pwm_out (pwm_out)
    );

initial PCLK = 1'b0;
    always #5 PCLK = ~PCLK;

// APB write
    task automatic apb_write;
        input [31:0] address;
        input [31:0] data;
        input [3:0]  strobe;
        begin
            @(negedge PCLK);
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b1;
            PADDR   = address;
            PWDATA  = data;
            PSTRB   = strobe;

@(negedge PCLK);
            PENABLE = 1'b1;

@(posedge PCLK);
            #1;

@(negedge PCLK);
            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = 32'd0;
            PWDATA  = 32'd0;
            PSTRB   = 4'b0000;
        end
    endtask

// APB read
    task automatic apb_read;
        input  [31:0] address;
        output [31:0] data;
        begin
            @(negedge PCLK);
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = address;
            PSTRB   = 4'b1111;

@(negedge PCLK);
            PENABLE = 1'b1;

#1;
            data = PRDATA;

@(posedge PCLK);
            #1;

@(negedge PCLK);
            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PADDR   = 32'd0;
            PSTRB   = 4'b0000;
        end
    endtask

task automatic check_value;
        input [255:0] test_name;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual === expected) begin
                $display("PASS: %0s | Actual = %08h",
                         test_name, actual);
                pass_count = pass_count + 1;
            end
            else begin
                $display("FAIL: %0s | Expected = %08h, Actual = %08h",
                         test_name, expected, actual);
                fail_count = fail_count + 1;
            end
        end
    endtask

task automatic check_condition;
        input [255:0] test_name;
        input condition;
        begin
            if (condition === 1'b1) begin
                $display("PASS: %0s", test_name);
                pass_count = pass_count + 1;
            end
            else begin
                $display("FAIL: %0s", test_name);
                fail_count = fail_count + 1;
            end
        end
    endtask

initial begin
        PRESETn    = 1'b0;
        PSEL       = 1'b0;
        PENABLE    = 1'b0;
        PWRITE     = 1'b0;
        PADDR      = 32'd0;
        PWDATA     = 32'd0;
        PSTRB      = 4'b0000;
        pass_count = 0;
        fail_count = 0;
        read_data  = 32'd0;
        high_count = 0;
        low_count  = 0;

$display("\n======================================");
        $display("            APB PWM TEST");
        $display("======================================");

repeat (3) @(negedge PCLK);
        PRESETn = 1'b1;
        repeat (2) @(negedge PCLK);

// TEST 1: Reset values
        $display("\nTEST 1: RESET VALUES");

apb_read(32'h00, read_data);
        check_value("CTRL reset", read_data, 32'd0);

apb_read(32'h04, read_data);
        check_value("PERIOD reset", read_data, 32'd0);

apb_read(32'h08, read_data);
        check_value("DUTY reset", read_data, 32'd0);

apb_read(32'h10, read_data);
        check_value("STATUS reset", read_data, 32'd0);

// TEST 2: Configure PWM period and duty
        $display("\nTEST 2: REGISTER CONFIGURATION");

apb_write(32'h04, 32'd10, 4'b1111);
        apb_read(32'h04, read_data);
        check_value("PERIOD register", read_data, 32'd10);

apb_write(32'h08, 32'd3, 4'b1111);
        apb_read(32'h08, read_data);
        check_value("DUTY register", read_data, 32'd3);

// TEST 3: Enable PWM
        $display("\nTEST 3: PWM ENABLE");

apb_write(32'h00, 32'd1, 4'b0001);
        apb_read(32'h00, read_data);
        check_value("PWM enabled", read_data, 32'd1);

apb_read(32'h10, read_data);
        check_value("STATUS enabled", read_data, 32'd1);

// TEST 4: Verify PWM high and low output
        $display("\nTEST 4: PWM OUTPUT");

high_count = 0;
        low_count  = 0;

// Observe multiple cycles after configuration settles
        repeat (2) @(negedge PCLK);

        for (i = 0; i <30; i = i + 1) begin
            @(posedge PCLK);
            #1;

if (pwm_out === 1'b1)
                high_count = high_count + 1;
            else if (pwm_out === 1'b0)
                low_count = low_count + 1;
        end

check_condition("PWM output has high cycles",
                        high_count > 0);

check_condition("PWM output has low cycles",
                        low_count > 0);

$display("INFO: High samples = %0d, Low samples = %0d",
                 high_count, low_count);

// TEST 5: Duty equal to zero
        $display("\nTEST 5: ZERO DUTY");

apb_write(32'h08, 32'd0, 4'b1111);
        repeat (3) @(negedge PCLK);
        check_condition("Zero duty keeps output low", !pwm_out);

// TEST 6: Duty greater than or equal to period
        $display("\nTEST 6: 100 PERCENT DUTY");

apb_write(32'h08, 32'd10, 4'b1111);
        repeat (3) @(negedge PCLK);
        check_condition("Duty equal to period keeps output high",
                        pwm_out);

// TEST 7: Disable PWM
        $display("\nTEST 7: PWM DISABLE");

apb_write(32'h00, 32'd0, 4'b0001);
        repeat (2) @(negedge PCLK);
        check_condition("PWM output low after disable", !pwm_out);

// TEST 8: Byte strobe
        $display("\nTEST 8: BYTE STROBE");

apb_write(32'h04, 32'h11223344, 4'b1111);
        apb_write(32'h04, 32'h0000AA00, 4'b0010);
        apb_read(32'h04, read_data);
        check_value("PERIOD byte-strobe update",
                    read_data, 32'h1122AA44);

// TEST 9: Invalid accesses
        $display("\nTEST 9: INVALID ACCESS");

apb_write(32'h0C, 32'h12345678, 4'b1111);
        check_condition("Write to read-only COUNT raises PSLVERR",
                        PSLVERR);

apb_write(32'h10, 32'h00000001, 4'b0001);
        check_condition("Write to read-only STATUS raises PSLVERR",
                        PSLVERR);

apb_write(32'h14, 32'h12345678, 4'b1111);
        check_condition("Invalid write raises PSLVERR",
                        PSLVERR);

apb_read(32'h14, read_data);
        check_condition("Invalid read raises PSLVERR",
                        PSLVERR);

// Summary
        $display("\n======================================");
        $display("PASS COUNT = %0d", pass_count);
        $display("FAIL COUNT = %0d", fail_count);

if (fail_count == 0)
            $display("APB PWM TESTS PASSED");
        else
            $display("APB PWM TESTS FAILED");

        $display("======================================\n");

$finish;
    end

endmodule