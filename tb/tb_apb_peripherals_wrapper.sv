
`timescale 1ns/1ps

module tb_apb_peripherals_wrapper;

    // =====================================================
    // CLOCK AND RESET
    // =====================================================
    reg clk;
    reg resetn;

    initial clk = 1'b0;
    always #5 clk = ~clk;   // 100 MHz

    // =====================================================
    // AXI4 WRITE ADDRESS
    // =====================================================
    reg  [31:0] s_awaddr;
    reg  [5:0]  s_awid;
    reg  [7:0]  s_awlen;
    reg  [1:0]  s_awsize;
    reg  [1:0]  s_awburst;
    reg         s_awvalid;
    wire        s_awready;

    // =====================================================
    // AXI4 WRITE DATA
    // =====================================================
    reg  [31:0] s_wdata;
    reg  [3:0]  s_wstrb;
    reg         s_wlast;
    reg         s_wvalid;
    wire        s_wready;

    // =====================================================
    // AXI4 WRITE RESPONSE
    // =====================================================
    wire [5:0] s_bid;
    wire [1:0] s_bresp;
    wire       s_bvalid;
    reg        s_bready;

    // =====================================================
    // AXI4 READ ADDRESS
    // =====================================================
    reg  [31:0] s_araddr;
    reg  [5:0]  s_arid;
    reg  [7:0]  s_arlen;
    reg  [1:0]  s_arsize;
    reg  [1:0]  s_arburst;
    reg         s_arvalid;
    wire        s_arready;

    // =====================================================
    // AXI4 READ DATA
    // =====================================================
    wire [31:0] s_rdata;
    wire [5:0]  s_rid;
    wire [1:0]  s_rresp;
    wire        s_rlast;
    wire        s_rvalid;
    reg         s_rready;

    // =====================================================
    // PERIPHERAL SIGNALS
    // =====================================================
    reg         uart_rx;
    wire        uart_tx;

    wire        spi_sclk;
    wire        spi_mosi;
    reg         spi_miso;
    wire        spi_cs_n;

    tri1        i2c_scl;
    tri1        i2c_sda;

    reg  [31:0] gpio_i;
    wire [31:0] gpio_o;
    wire [31:0] gpio_oe;

    wire        gpio_irq;
    wire        timer_irq;
    wire        decode_error;

    integer pass_count;
    integer fail_count;

    reg [31:0] read_value;

    // =====================================================
    // DUT
    // =====================================================
    apb_peripherals_wrapper dut (
        .clk          (clk),
        .resetn       (resetn),

        .s_awaddr     (s_awaddr),
        .s_awid       (s_awid),
        .s_awlen      (s_awlen),
        .s_awsize     (s_awsize),
        .s_awburst    (s_awburst),
        .s_awvalid    (s_awvalid),
        .s_awready    (s_awready),

        .s_wdata      (s_wdata),
        .s_wstrb      (s_wstrb),
        .s_wlast      (s_wlast),
        .s_wvalid     (s_wvalid),
        .s_wready     (s_wready),

        .s_bid        (s_bid),
        .s_bresp      (s_bresp),
        .s_bvalid     (s_bvalid),
        .s_bready     (s_bready),

        .s_araddr     (s_araddr),
        .s_arid       (s_arid),
        .s_arlen      (s_arlen),
        .s_arsize     (s_arsize),
        .s_arburst    (s_arburst),
        .s_arvalid    (s_arvalid),
        .s_arready    (s_arready),

        .s_rdata      (s_rdata),
        .s_rid        (s_rid),
        .s_rresp      (s_rresp),
        .s_rlast      (s_rlast),
        .s_rvalid     (s_rvalid),
        .s_rready     (s_rready),

        .uart_rx      (uart_rx),
        .uart_tx      (uart_tx),

        .spi_sclk     (spi_sclk),
        .spi_mosi     (spi_mosi),
        .spi_miso     (spi_miso),
        .spi_cs_n     (spi_cs_n),

        .i2c_scl      (i2c_scl),
        .i2c_sda      (i2c_sda),

        .gpio_i       (gpio_i),
        .gpio_o       (gpio_o),
        .gpio_oe      (gpio_oe),

        .gpio_irq     (gpio_irq),
        .timer_irq    (timer_irq),
        .decode_error (decode_error)
    );

    // =====================================================
    // AXI WRITE TASK
    // Single-beat write transaction
    // =====================================================
    task automatic axi_write;
        input [31:0] address;
        input [31:0] data;
        input [5:0]  transaction_id;

        integer timeout_count;
        reg address_done;
        reg data_done;
        reg response_done;

        begin
            address_done  = 1'b0;
            data_done     = 1'b0;
            response_done = 1'b0;
            timeout_count = 0;

            // -------------------------------
            // WRITE ADDRESS CHANNEL
            // -------------------------------
            @(negedge clk);
            s_awaddr  = address;
            s_awid    = transaction_id;
            s_awlen   = 8'd0;
            s_awsize  = 2'b10;   // 4 bytes
            s_awburst = 2'b01;   // INCR
            s_awvalid = 1'b1;

            while (!address_done && timeout_count < 100) begin
                @(posedge clk);
                if (s_awready)
                    address_done = 1'b1;
                timeout_count = timeout_count + 1;
            end

            @(negedge clk);
            s_awvalid = 1'b0;

            if (!address_done) begin
                $display("FAIL: AW timeout addr=%08h", address);
                fail_count = fail_count + 1;
            end
            else begin
                // -------------------------------
                // WRITE DATA CHANNEL
                // -------------------------------
                s_wdata  = data;
                s_wstrb  = 4'b1111;
                s_wlast  = 1'b1;
                s_wvalid = 1'b1;

                timeout_count = 0;

                while (!data_done && timeout_count < 100) begin
                    @(posedge clk);
                    if (s_wready)
                        data_done = 1'b1;
                    timeout_count = timeout_count + 1;
                end

                @(negedge clk);
                s_wvalid = 1'b0;

                if (!data_done) begin
                    $display("FAIL: W timeout addr=%08h", address);
                    fail_count = fail_count + 1;
                end
                else begin
                    // -------------------------------
                    // WRITE RESPONSE CHANNEL
                    // -------------------------------
                    s_bready = 1'b1;
                    timeout_count = 0;

                    while (!response_done && timeout_count < 100) begin
                        @(posedge clk);
                        if (s_bvalid) begin
                            response_done = 1'b1;

                            if (s_bid !== transaction_id) begin
                                $display(
                                    "FAIL: BID mismatch addr=%08h expected=%0d got=%0d",
                                    address, transaction_id, s_bid
                                );
                                fail_count = fail_count + 1;
                            end
                            else if (s_bresp !== 2'b00) begin
                                $display(
                                    "FAIL: BRESP error addr=%08h BRESP=%b",
                                    address, s_bresp
                                );
                                fail_count = fail_count + 1;
                            end
                            else begin
                                $display(
                                    "PASS: WRITE addr=%08h data=%08h ID=%0d",
                                    address, data, transaction_id
                                );
                                pass_count = pass_count + 1;
                            end
                        end
                        timeout_count = timeout_count + 1;
                    end

                    @(negedge clk);
                    s_bready = 1'b0;

                    if (!response_done) begin
                        $display("FAIL: B response timeout addr=%08h", address);
                        fail_count = fail_count + 1;
                    end
                end
            end

            @(negedge clk);
        end
    endtask

    // =====================================================
    // AXI READ TASK
    // Single-beat read transaction
    // =====================================================
    task automatic axi_read_check;
        input [31:0] address;
        input [31:0] expected_data;
        input [5:0]  transaction_id;

        integer timeout_count;
        reg address_done;
        reg response_done;
        reg [31:0] actual_data;

        begin
            address_done  = 1'b0;
            response_done = 1'b0;
            actual_data   = 32'b0;
            timeout_count = 0;

            // -------------------------------
            // READ ADDRESS CHANNEL
            // -------------------------------
            @(negedge clk);
            s_araddr  = address;
            s_arid    = transaction_id;
            s_arlen   = 8'd0;
            s_arsize  = 2'b10;
            s_arburst = 2'b01;
            s_arvalid = 1'b1;

            while (!address_done && timeout_count < 100) begin
                @(posedge clk);
                if (s_arready)
                    address_done = 1'b1;
                timeout_count = timeout_count + 1;
            end

            @(negedge clk);
            s_arvalid = 1'b0;

            if (!address_done) begin
                $display("FAIL: AR timeout addr=%08h", address);
                fail_count = fail_count + 1;
            end
            else begin
                // -------------------------------
                // READ DATA CHANNEL
                // -------------------------------
                s_rready = 1'b1;
                timeout_count = 0;

                while (!response_done && timeout_count < 100) begin
                    @(posedge clk);

                    if (s_rvalid) begin
                        response_done = 1'b1;
                        actual_data = s_rdata;

                        if (s_rid !== transaction_id) begin
                            $display(
                                "FAIL: RID mismatch addr=%08h expected=%0d got=%0d",
                                address, transaction_id, s_rid
                            );
                            fail_count = fail_count + 1;
                        end
                        else if (s_rresp !== 2'b00) begin
                            $display(
                                "FAIL: RRESP error addr=%08h RRESP=%b",
                                address, s_rresp
                            );
                            fail_count = fail_count + 1;
                        end
                        else if (s_rlast !== 1'b1) begin
                            $display(
                                "FAIL: RLAST not asserted addr=%08h",
                                address
                            );
                            fail_count = fail_count + 1;
                        end
                        else if (actual_data !== expected_data) begin
                            $display(
                                "FAIL: READ addr=%08h expected=%08h got=%08h",
                                address, expected_data, actual_data
                            );
                            fail_count = fail_count + 1;
                        end
                        else begin
                            $display(
                                "PASS: READ  addr=%08h data=%08h ID=%0d",
                                address, actual_data, transaction_id
                            );
                            pass_count = pass_count + 1;
                        end
                    end

                    timeout_count = timeout_count + 1;
                end

                @(negedge clk);
                s_rready = 1'b0;

                if (!response_done) begin
                    $display("FAIL: R response timeout addr=%08h", address);
                    fail_count = fail_count + 1;
                end
            end

            @(negedge clk);
        end
    endtask

    // =====================================================
    // MAIN TEST
    // =====================================================
    initial begin
        resetn = 1'b0;

        s_awaddr  = 0;
        s_awid    = 0;
        s_awlen   = 0;
        s_awsize  = 0;
        s_awburst = 0;
        s_awvalid = 0;

        s_wdata  = 0;
        s_wstrb  = 0;
        s_wlast  = 0;
        s_wvalid = 0;
        s_bready = 0;

        s_araddr  = 0;
        s_arid    = 0;
        s_arlen   = 0;
        s_arsize  = 0;
        s_arburst = 0;
        s_arvalid = 0;
        s_rready  = 0;

        uart_rx = 1'b1;
        spi_miso = 1'b0;
        gpio_i = 32'hA5A5_5A5A;

        pass_count = 0;
        fail_count = 0;

        $dumpfile("vvp/apb_peripherals_wrapper.vcd");
        $dumpvars(0, tb_apb_peripherals_wrapper);

        repeat (5) @(negedge clk);
        resetn = 1'b1;
        repeat (5) @(negedge clk);

        $display("");
        $display("==============================================");
        $display(" APB PERIPHERALS WRAPPER TEST START");
        $display("==============================================");

        // -------------------------------------------------
        // UART: BAUD_DIV at base + 0x04
        // -------------------------------------------------
        axi_write(32'h0000_0004, 32'd32, 6'd1);
        axi_read_check(32'h0000_0004, 32'd32, 6'd2);

        // -------------------------------------------------
        // SPI: CLKDIV at base + 0x04
        // -------------------------------------------------
        axi_write(32'h0001_0004, 32'd8, 6'd3);
        axi_read_check(32'h0001_0004, 32'd8, 6'd4);

        // -------------------------------------------------
        // I2C: SLAVE_ADDR at base + 0x04
        // -------------------------------------------------
        axi_write(32'h0002_0004, 32'h0000_0052, 6'd5);
        axi_read_check(32'h0002_0004, 32'h0000_0052, 6'd6);

        // -------------------------------------------------
        // GPIO: DIR and OUT registers
        // -------------------------------------------------
        axi_write(32'h0003_0000, 32'h0000_00FF, 6'd7);
        axi_read_check(32'h0003_0000, 32'h0000_00FF, 6'd8);

        axi_write(32'h0003_0004, 32'h0000_00A5, 6'd9);
        axi_read_check(32'h0003_0004, 32'h0000_00A5, 6'd10);

        // -------------------------------------------------
        // TIMER: LOAD register
        // -------------------------------------------------
        axi_write(32'h0004_0004, 32'd100, 6'd11);
        axi_read_check(32'h0004_0004, 32'd100, 6'd12);

        // -------------------------------------------------
        // PWM: PERIOD and DUTY registers
        // -------------------------------------------------
        axi_write(32'h0005_0004, 32'd20, 6'd13);
        axi_read_check(32'h0005_0004, 32'd20, 6'd14);

        axi_write(32'h0005_0008, 32'd7, 6'd15);
        axi_read_check(32'h0005_0008, 32'd7, 6'd16);

        // -------------------------------------------------
        // GPIO external output check
        // -------------------------------------------------
        repeat (3) @(negedge clk);

        if (gpio_o[7:0] === 8'hA5 &&
            gpio_oe[7:0] === 8'hFF) begin
            $display("PASS: GPIO output and output-enable");
            pass_count = pass_count + 1;
        end
        else begin
            $display(
                "FAIL: GPIO output check gpio_o=%08h gpio_oe=%08h",
                gpio_o, gpio_oe
            );
            fail_count = fail_count + 1;
        end

        // -------------------------------------------------
        // Check mapped address decoding
        // -------------------------------------------------
        if (decode_error === 1'b0) begin
            $display("PASS: No decoder error after valid accesses");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Decoder error asserted");
            fail_count = fail_count + 1;
        end

        // -------------------------------------------------
        // SUMMARY
        // -------------------------------------------------
        $display("");
        $display("==============================================");
        $display(" WRAPPER TEST SUMMARY");
        $display(" PASSED : %0d", pass_count);
        $display(" FAILED : %0d", fail_count);
        $display("==============================================");

        if (fail_count == 0)
            $display("OVERALL RESULT: PASS");
        else
            $display("OVERALL RESULT: FAIL");

        $finish;
    end

    // Global timeout guard
    initial begin
        #200000;
        $display("FATAL: Testbench global timeout");
        $finish;
    end

endmodule
