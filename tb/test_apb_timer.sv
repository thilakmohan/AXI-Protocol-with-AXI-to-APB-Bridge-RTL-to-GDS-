
`timescale 1ns/1ps

module test_apb_timer;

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
    wire        irq;

    integer pass_count;
    integer fail_count;

    reg [31:0] read_data;

    // --------------------------------------------------
    // DUT
    // --------------------------------------------------

    apb_timer dut (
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
        .irq     (irq)
    );

    // 100 MHz clock
    initial PCLK = 1'b0;
    always #5 PCLK = ~PCLK;

    // --------------------------------------------------
    // APB WRITE TASK
    // --------------------------------------------------

    task automatic apb_write;
        input [31:0] address;
        input [31:0] data;
        input [3:0]  strobe;
        begin
            // Setup phase
            @(negedge PCLK);
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b1;
            PADDR   = address;
            PWDATA  = data;
            PSTRB   = strobe;

            // Access phase
            @(negedge PCLK);
            PENABLE = 1'b1;

            @(posedge PCLK);
            #1;

            // Return to idle
            @(negedge PCLK);
            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = 32'd0;
            PWDATA  = 32'd0;
            PSTRB   = 4'b0000;
        end
    endtask

    // --------------------------------------------------
    // APB READ TASK
    // --------------------------------------------------

    task automatic apb_read;
        input  [31:0] address;
        output [31:0] data;
        begin
            // Setup phase
            @(negedge PCLK);
            PSEL    = 1'b1;
            PENABLE = 1'b0;
            PWRITE  = 1'b0;
            PADDR   = address;
            PSTRB   = 4'b1111;

            // Access phase
            @(negedge PCLK);
            PENABLE = 1'b1;

            #1;
            data = PRDATA;

            @(posedge PCLK);
            #1;

            // Return to idle
            @(negedge PCLK);
            PSEL    = 1'b0;
            PENABLE = 1'b0;
            PADDR   = 32'd0;
            PSTRB   = 4'b0000;
        end
    endtask

    // --------------------------------------------------
    // CHECK TASKS
    // --------------------------------------------------

    task automatic check_value;
        input [255:0] test_name;
        input [31:0]  actual;
        input [31:0]  expected;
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
        input         condition;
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

    // --------------------------------------------------
    // MAIN TEST SEQUENCE
    // --------------------------------------------------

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

        $display("\n======================================");
        $display("          APB TIMER TEST");
        $display("======================================");

        // Reset
        repeat (3) @(negedge PCLK);
        PRESETn = 1'b1;
        repeat (2) @(negedge PCLK);

        // ==============================================
        // TEST 1: RESET VALUES
        // ==============================================

        $display("\nTEST 1: RESET VALUES");

        apb_read(32'h00, read_data);
        check_value("CTRL reset", read_data, 32'h00000000);

        apb_read(32'h04, read_data);
        check_value("LOAD reset", read_data, 32'h00000000);

        apb_read(32'h08, read_data);
        check_value("COUNT reset", read_data, 32'h00000000);

        apb_read(32'h0C, read_data);
        check_value("STATUS reset", read_data, 32'h00000000);

        apb_read(32'h10, read_data);
        check_value("IRQ_EN reset", read_data, 32'h00000000);

        // ==============================================
        // TEST 2: REGISTER CONFIGURATION
        // ==============================================

        $display("\nTEST 2: REGISTER CONFIGURATION");

        apb_write(32'h04, 32'd5, 4'b1111);
        apb_read(32'h04, read_data);
        check_value("LOAD register write/read",
                    read_data, 32'd5);

        apb_write(32'h10, 32'd1, 4'b0001);
        apb_read(32'h10, read_data);
        check_value("IRQ_EN register write/read",
                    read_data, 32'd1);

        // ==============================================
        // TEST 3: ONE-SHOT COUNTDOWN
        // ==============================================

        $display("\nTEST 3: ONE-SHOT COUNTDOWN");

        // Clear any previous timeout flag
        apb_write(32'h0C, 32'd1, 4'b0001);

        // Set reload value to five
        apb_write(32'h04, 32'd5, 4'b1111);

        // Enable timer in one-shot mode
        apb_write(32'h00, 32'd1, 4'b0001);

        // Check counter before it expires.
        // Hierarchical observation avoids APB-read latency here.
        @(negedge PCLK);

        if ((dut.timer_count >= 32'd1) &&
            (dut.timer_count <= 32'd5)) begin
            $display("PASS: Counter loaded and counting, COUNT=%0d",
                     dut.timer_count);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Counter not loaded correctly, COUNT=%0d",
                     dut.timer_count);
            fail_count = fail_count + 1;
        end

        // Wait for one-shot timeout
        wait (dut.timeout_flag == 1'b1);
        @(negedge PCLK);

        apb_read(32'h0C, read_data);
        check_value("Timeout flag set", read_data, 32'd1);

        check_condition("IRQ asserted after timeout", irq);

        apb_read(32'h00, read_data);
        check_value("One-shot timer stopped",
                    read_data & 32'd1, 32'd0);

        apb_read(32'h08, read_data);
        check_value("One-shot count reaches zero",
                    read_data, 32'd0);

        // ==============================================
        // TEST 4: CLEAR TIMEOUT FLAG
        // ==============================================

        $display("\nTEST 4: CLEAR TIMEOUT FLAG");

        apb_write(32'h0C, 32'd1, 4'b0001);

        apb_read(32'h0C, read_data);
        check_value("Timeout flag cleared",
                    read_data, 32'd0);

        check_condition("IRQ deasserted after clear", !irq);

        // ==============================================
        // TEST 5: PERIODIC MODE
        // ==============================================

        $display("\nTEST 5: PERIODIC MODE");

        apb_write(32'h04, 32'd4, 4'b1111);

        // CTRL[0] = enable, CTRL[1] = periodic mode
        apb_write(32'h00, 32'd3, 4'b0001);

        // Wait for several reloads
        repeat (12) @(negedge PCLK);

        apb_read(32'h0C, read_data);
        check_value("Periodic timeout flag set",
                    read_data, 32'd1);

        apb_read(32'h08, read_data);

        if ((read_data >= 32'd1) && (read_data <= 32'd4)) begin
            $display("PASS: Periodic timer reloaded, COUNT=%0d",
                     read_data);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Periodic timer count out of range, COUNT=%0d",
                     read_data);
            fail_count = fail_count + 1;
        end

        // Disable timer while retaining periodic-mode selection
        apb_write(32'h00, 32'd2, 4'b0001);

        // Clear timeout flag
        apb_write(32'h0C, 32'd1, 4'b0001);

        check_condition("IRQ deasserted after periodic flag clear",
                        !irq);

        // ==============================================
        // TEST 6: BYTE STROBE
        // ==============================================

        $display("\nTEST 6: BYTE STROBE");

        apb_write(32'h04, 32'h11223344, 4'b1111);
        apb_write(32'h04, 32'h0000AA00, 4'b0010);

        apb_read(32'h04, read_data);
        check_value("LOAD byte-strobe update",
                    read_data, 32'h1122AA44);

        // ==============================================
        // TEST 7: INVALID ACCESS
        // ==============================================

        $display("\nTEST 7: INVALID ACCESS");

        // COUNT is read-only
        apb_write(32'h08, 32'h12345678, 4'b1111);
        check_condition("Write to read-only COUNT raises PSLVERR",
                        PSLVERR);

        // Invalid register write
        apb_write(32'h14, 32'h12345678, 4'b1111);
        check_condition("Invalid register write raises PSLVERR",
                        PSLVERR);

        // Invalid register read
        apb_read(32'h14, read_data);
        check_condition("Invalid register read raises PSLVERR",
                        PSLVERR);

        // ==============================================
        // SUMMARY
        // ==============================================

        $display("\n======================================");
        $display("PASS COUNT = %0d", pass_count);
        $display("FAIL COUNT = %0d", fail_count);

        if (fail_count == 0)
            $display("APB TIMER TESTS PASSED");
        else
            $display("APB TIMER TESTS FAILED");

        $display("======================================\n");

        $finish;
    end

endmodule
