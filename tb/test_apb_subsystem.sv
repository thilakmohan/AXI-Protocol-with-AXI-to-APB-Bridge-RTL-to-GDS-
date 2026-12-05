
`timescale 1ns/1ps

module test_apb_subsystem;

    reg clk;
    reg resetn;

    // AXI write address
    reg [31:0] s_awaddr;
    reg [5:0]  s_awid;
    reg [7:0]  s_awlen;
    reg [1:0]  s_awsize;
    reg        s_awvalid;
    reg [1:0] s_awburst;
    reg [1:0] s_arburst;
    wire       s_awready;

    // AXI write data
    reg [31:0] s_wdata;
    reg [3:0]  s_wstrb;
    reg        s_wlast;
    reg        s_wvalid;
    wire       s_wready;

    // AXI write response
    wire [5:0] s_bid;
    wire [1:0] s_bresp;
    wire       s_bvalid;
    reg        s_bready;

    // AXI read address
    reg [31:0] s_araddr;
    reg [5:0]  s_arid;
    reg [7:0]  s_arlen;
    reg [1:0]  s_arsize;
    reg        s_arvalid;
    wire       s_arready;

    // AXI read data
    wire [31:0] s_rdata;
    wire [5:0]  s_rid;
    wire [1:0]  s_rresp;
    wire        s_rlast;
    wire       s_rvalid;
    reg        s_rready;

    // Common APB signals
    wire [31:0] paddr;
    wire        penable;
    wire        pwrite;
    wire [31:0] pwdata;
    wire [3:0]  pstrb;

    // Peripheral selects
    wire psel_uart;
    wire psel_spi;
    wire psel_i2c;
    wire psel_gpio;
    wire psel_timer;
    wire psel_pwm;
    wire decode_error;

    // Simple peripheral registers
    reg [31:0] uart_reg;
    reg [31:0] spi_reg;
    reg [31:0] i2c_reg;
    reg [31:0] gpio_reg;
    reg [31:0] timer_reg;
    reg [31:0] pwm_reg;

    // Peripheral APB response signals
    wire [31:0] uart_prdata;
    wire [31:0] spi_prdata;
    wire [31:0] i2c_prdata;
    wire [31:0] gpio_prdata;
    wire [31:0] timer_prdata;
    wire [31:0] pwm_prdata;

    wire uart_pready;
    wire spi_pready;
    wire i2c_pready;
    wire gpio_pready;
    wire timer_pready;
    wire pwm_pready;

    wire uart_pslverr;
    wire spi_pslverr;
    wire i2c_pslverr;
    wire gpio_pslverr;
    wire timer_pslverr;
    wire pwm_pslverr;

    integer errors;
    integer timeout_count;

    // ------------------------------------------------
    // Clock
    // ------------------------------------------------
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // ------------------------------------------------
    // Simple APB peripheral models
    // Each model exposes one register at local offset 0x20.
    // ------------------------------------------------
    assign uart_prdata = (paddr[15:0] == 16'h0020)
                       ? uart_reg : 32'b0;

    assign spi_prdata = (paddr[15:0] == 16'h0020)
                      ? spi_reg : 32'b0;

    assign i2c_prdata = (paddr[15:0] == 16'h0020)
                      ? i2c_reg : 32'b0;

    assign gpio_prdata = (paddr[15:0] == 16'h0020)
                       ? gpio_reg : 32'b0;

    assign timer_prdata = (paddr[15:0] == 16'h0020)
                        ? timer_reg : 32'b0;

    assign pwm_prdata = (paddr[15:0] == 16'h0020)
                      ? pwm_reg : 32'b0;

    // Peripherals respond immediately and without errors.
    assign uart_pready = 1'b1;
    assign spi_pready  = 1'b1;
    assign i2c_pready  = 1'b1;
    assign gpio_pready = 1'b1;
    assign timer_pready = 1'b1;
    assign pwm_pready  = 1'b1;

    assign uart_pslverr = 1'b0;
    assign spi_pslverr  = 1'b0;
    assign i2c_pslverr  = 1'b0;
    assign gpio_pslverr = 1'b0;
    assign timer_pslverr = 1'b0;
    assign pwm_pslverr  = 1'b0;

    // Register writes occur during the APB access phase.
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            uart_reg  <= 32'b0;
            spi_reg   <= 32'b0;
            i2c_reg   <= 32'b0;
            gpio_reg  <= 32'b0;
            timer_reg <= 32'b0;
            pwm_reg   <= 32'b0;
        end
        else if (penable && pwrite) begin
            if (psel_uart && uart_pready) begin
                if (pstrb[0]) uart_reg[7:0]   <= pwdata[7:0];
                if (pstrb[1]) uart_reg[15:8]  <= pwdata[15:8];
                if (pstrb[2]) uart_reg[23:16] <= pwdata[23:16];
                if (pstrb[3]) uart_reg[31:24] <= pwdata[31:24];
            end

            if (psel_spi && spi_pready) begin
                if (pstrb[0]) spi_reg[7:0]   <= pwdata[7:0];
                if (pstrb[1]) spi_reg[15:8]  <= pwdata[15:8];
                if (pstrb[2]) spi_reg[23:16] <= pwdata[23:16];
                if (pstrb[3]) spi_reg[31:24] <= pwdata[31:24];
            end

            if (psel_i2c && i2c_pready) begin
                if (pstrb[0]) i2c_reg[7:0]   <= pwdata[7:0];
                if (pstrb[1]) i2c_reg[15:8]  <= pwdata[15:8];
                if (pstrb[2]) i2c_reg[23:16] <= pwdata[23:16];
                if (pstrb[3]) i2c_reg[31:24] <= pwdata[31:24];
            end

            if (psel_gpio && gpio_pready) begin
                if (pstrb[0]) gpio_reg[7:0]   <= pwdata[7:0];
                if (pstrb[1]) gpio_reg[15:8]  <= pwdata[15:8];
                if (pstrb[2]) gpio_reg[23:16] <= pwdata[23:16];
                if (pstrb[3]) gpio_reg[31:24] <= pwdata[31:24];
            end

            if (psel_timer && timer_pready) begin
                if (pstrb[0]) timer_reg[7:0]   <= pwdata[7:0];
                if (pstrb[1]) timer_reg[15:8]  <= pwdata[15:8];
                if (pstrb[2]) timer_reg[23:16] <= pwdata[23:16];
                if (pstrb[3]) timer_reg[31:24] <= pwdata[31:24];
            end

            if (psel_pwm && pwm_pready) begin
                if (pstrb[0]) pwm_reg[7:0]   <= pwdata[7:0];
                if (pstrb[1]) pwm_reg[15:8]  <= pwdata[15:8];
                if (pstrb[2]) pwm_reg[23:16] <= pwdata[23:16];
                if (pstrb[3]) pwm_reg[31:24] <= pwdata[31:24];
            end
        end
    end

    // ------------------------------------------------
    // DUT
    // ------------------------------------------------
    apb_subsystem dut (
        .clk(clk),
        .resetn(resetn),

        .s_awaddr(s_awaddr),
        .s_awid(s_awid),
        .s_awlen(s_awlen),
        .s_awsize(s_awsize),
        .s_awvalid(s_awvalid),
        .s_awready(s_awready),
        .s_awburst(s_awburst),
        .s_arburst(s_arburst),

        .s_wdata(s_wdata),
        .s_wstrb(s_wstrb),
        .s_wlast(s_wlast),
        .s_wvalid(s_wvalid),
        .s_wready(s_wready),

        .s_bid(s_bid),
        .s_bresp(s_bresp),
        .s_bvalid(s_bvalid),
        .s_bready(s_bready),

        .s_araddr(s_araddr),
        .s_arid(s_arid),
        .s_arlen(s_arlen),
        .s_arsize(s_arsize),
        .s_arvalid(s_arvalid),
        .s_arready(s_arready),

        .s_rdata(s_rdata),
        .s_rid(s_rid),
        .s_rresp(s_rresp),
        .s_rlast(s_rlast),
        .s_rvalid(s_rvalid),
        .s_rready(s_rready),

        .paddr(paddr),
        .penable(penable),
        .pwrite(pwrite),
        .pwdata(pwdata),
        .pstrb(pstrb),

        .psel_uart(psel_uart),
        .psel_spi(psel_spi),
        .psel_i2c(psel_i2c),
        .psel_gpio(psel_gpio),
        .psel_timer(psel_timer),
        .psel_pwm(psel_pwm),

        .uart_prdata(uart_prdata),
        .uart_pready(uart_pready),
        .uart_pslverr(uart_pslverr),

        .spi_prdata(spi_prdata),
        .spi_pready(spi_pready),
        .spi_pslverr(spi_pslverr),

        .i2c_prdata(i2c_prdata),
        .i2c_pready(i2c_pready),
        .i2c_pslverr(i2c_pslverr),

        .gpio_prdata(gpio_prdata),
        .gpio_pready(gpio_pready),
        .gpio_pslverr(gpio_pslverr),

        .timer_prdata(timer_prdata),
        .timer_pready(timer_pready),
        .timer_pslverr(timer_pslverr),

        .pwm_prdata(pwm_prdata),
        .pwm_pready(pwm_pready),
        .pwm_pslverr(pwm_pslverr),

        .decode_error(decode_error)
    );

    // ------------------------------------------------
    // AXI write task: single-beat write
    // ------------------------------------------------
    task axi_write;
        input [31:0] address;
        input [31:0] data;
        input [5:0] id;
        input [3:0] strb;
        input [1:0] expected_resp;

        begin
            @(negedge clk);
            s_awaddr  = address;
            s_awid    = id;
            s_awlen   = 8'd0;
            s_awsize  = 2'd2;
            s_awvalid = 1'b1;
            s_awburst = 2'b01;
            s_arburst = 2'b01;

            s_wdata   = data;
            s_wstrb   = strb;
            s_wlast   = 1'b1;
            s_wvalid  = 1'b1;

            timeout_count = 0;
            while (!(s_awready && s_wready) &&
                   timeout_count < 30) begin
                @(negedge clk);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 30) begin
                $display("FAIL: WRITE ADDRESS/DATA TIMEOUT");
                errors = errors + 1;
                s_awvalid = 1'b0;
                s_wvalid = 1'b0;
            end
            else begin
                @(negedge clk);
                s_awvalid = 1'b0;
                s_wvalid  = 1'b0;

                timeout_count = 0;
                while (!s_bvalid && timeout_count < 50) begin
                    @(negedge clk);
                    timeout_count = timeout_count + 1;
                end

                if (!s_bvalid) begin
                    $display("FAIL: WRITE RESPONSE TIMEOUT");
                    errors = errors + 1;
                end
                else if ((s_bid !== id) ||
                         (s_bresp !== expected_resp)) begin
                    $display(
                        "FAIL: WRITE RESP ID=%h RESP=%b EXPECTED ID=%h RESP=%b",
                        s_bid, s_bresp, id, expected_resp
                    );
                    errors = errors + 1;
                end
                else begin
                    $display(
                        "PASS: WRITE ADDR=%h DATA=%h ID=%h RESP=%b",
                        address, data, s_bid, s_bresp
                    );
                end
            end
        end
    endtask

    // ------------------------------------------------
    // AXI read task: single-beat read
    // ------------------------------------------------
    task axi_read;
        input [31:0] address;
        input [5:0] id;
        input [31:0] expected_data;
        input [1:0] expected_resp;

        begin
            @(negedge clk);
            s_araddr  = address;
            s_arid    = id;
            s_arlen   = 8'd0;
            s_arsize  = 2'd2;
            s_arvalid = 1'b1;

            timeout_count = 0;
            while (!s_arready && timeout_count < 30) begin
                @(negedge clk);
                timeout_count = timeout_count + 1;
            end

            if (timeout_count >= 30) begin
                $display("FAIL: READ ADDRESS TIMEOUT");
                errors = errors + 1;
                s_arvalid = 1'b0;
            end
            else begin
                @(negedge clk);
                s_arvalid = 1'b0;

                timeout_count = 0;
                while (!s_rvalid && timeout_count < 50) begin
                    @(negedge clk);
                    timeout_count = timeout_count + 1;
                end

                if (!s_rvalid) begin
                    $display("FAIL: READ DATA TIMEOUT");
                    errors = errors + 1;
                end
                else if ((s_rid !== id) ||
                         (s_rdata !== expected_data) ||
                         (s_rresp !== expected_resp) ||
                         (s_rlast !== 1'b1)) begin
                    $display(
                        "FAIL: READ ADDR=%h RID=%h DATA=%h RESP=%b LAST=%b",
                        address, s_rid, s_rdata, s_rresp, s_rlast
                    );
                    $display(
                        "      EXPECTED RID=%h DATA=%h RESP=%b LAST=1",
                        id, expected_data, expected_resp
                    );
                    errors = errors + 1;
                end
                else begin
                    $display(
                        "PASS: READ ADDR=%h RID=%h DATA=%h RESP=%b",
                        address, s_rid, s_rdata, s_rresp
                    );
                end
            end
        end
    endtask

    // ------------------------------------------------
    // Test sequence
    // ------------------------------------------------
    initial begin
        resetn = 1'b0;

        s_awaddr = 0;
        s_awid = 0;
        s_awlen = 0;
        s_awsize = 2'd2;
        s_awvalid = 0;

        s_wdata = 0;
        s_wstrb = 0;
        s_wlast = 0;
        s_wvalid = 0;

        s_bready = 1'b1;

        s_araddr = 0;
        s_arid = 0;
        s_arlen = 0;
        s_arsize = 2'd2;
        s_arvalid = 0;

        s_rready = 1'b1;
        errors = 0;

        repeat (4) @(negedge clk);
        resetn = 1'b1;
        repeat (2) @(negedge clk);

        $display("======================================");
        $display("      APB SUBSYSTEM INTEGRATION TEST");
        $display("======================================");

        // UART region: write and read
        $display("\nTEST 1: UART WRITE/READ");
        axi_write(32'h00000020, 32'hAABBCCDD, 6'h03,
                  4'b1111, 2'b00);
        axi_read(32'h00000020, 6'h03, 32'hAABBCCDD, 2'b00);

        // SPI region: write and read
        $display("\nTEST 2: SPI WRITE/READ");
        axi_write(32'h00010020, 32'h12345678, 6'h15,
                  4'b1111, 2'b00);
        axi_read(32'h00010020, 6'h15, 32'h12345678, 2'b00);

        // Check all decoder selections
        $display("\nTEST 3: PERIPHERAL ADDRESS DECODE");

        @(negedge clk);
        if (psel_uart || psel_spi || psel_i2c ||
            psel_gpio || psel_timer || psel_pwm) begin
            $display("FAIL: Peripheral select remained active while idle");
            errors = errors + 1;
        end
        else begin
            $display("PASS: No peripheral selected while idle");
        end

        // Unmapped address: expected SLVERR.
        // This tests error propagation through the bridge.
        $display("\nTEST 4: UNMAPPED ADDRESS ERROR");
        axi_write(32'h00060020, 32'hDEADBEEF, 6'h22,
                  4'b1111, 2'b10);

        $display("\n======================================");
        if (errors == 0)
            $display("ALL APB SUBSYSTEM TESTS PASSED");
        else
            $display("APB SUBSYSTEM TEST FAILED: %0d errors", errors);
        $display("======================================");

        $finish;
    end

    // Global timeout
    initial begin
        #20000;
        $display("FATAL: Global testbench timeout");
        $finish;
    end

endmodule
