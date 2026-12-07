`timescale 1ns/1ps

module tb_axi4_full_comprehensive;

    reg clk;
    reg resetn;

    // Master 0
    reg  [31:0] m0_awaddr;
    reg  [3:0]  m0_awid;
    reg  [7:0]  m0_awlen;
    reg  [2:0]  m0_awsize;
    reg  [1:0]  m0_awburst;
    reg         m0_awvalid;
    wire        m0_awready;
    reg  [31:0] m0_wdata;
    reg  [3:0]  m0_wstrb;
    reg         m0_wlast;
    reg         m0_wvalid;
    wire        m0_wready;
    wire [3:0]  m0_bid;
    wire [1:0]  m0_bresp;
    wire        m0_bvalid;
    reg         m0_bready;
    reg  [31:0] m0_araddr;
    reg  [3:0]  m0_arid;
    reg  [7:0]  m0_arlen;
    reg  [2:0]  m0_arsize;
    reg  [1:0]  m0_arburst;
    reg         m0_arvalid;
    wire        m0_arready;
    wire [31:0] m0_rdata;
    wire [3:0]  m0_rid;
    wire [1:0]  m0_rresp;
    wire        m0_rlast;
    wire        m0_rvalid;
    reg         m0_rready;

    // Master 1
    reg  [31:0] m1_awaddr;
    reg  [3:0]  m1_awid;
    reg  [7:0]  m1_awlen;
    reg  [2:0]  m1_awsize;
    reg  [1:0]  m1_awburst;
    reg         m1_awvalid;
    wire        m1_awready;
    reg  [31:0] m1_wdata;
    reg  [3:0]  m1_wstrb;
    reg         m1_wlast;
    reg         m1_wvalid;
    wire        m1_wready;
    wire [3:0]  m1_bid;
    wire [1:0]  m1_bresp;
    wire        m1_bvalid;
    reg         m1_bready;
    reg  [31:0] m1_araddr;
    reg  [3:0]  m1_arid;
    reg  [7:0]  m1_arlen;
    reg  [2:0]  m1_arsize;
    reg  [1:0]  m1_arburst;
    reg         m1_arvalid;
    wire        m1_arready;
    wire [31:0] m1_rdata;
    wire [3:0]  m1_rid;
    wire [1:0]  m1_rresp;
    wire        m1_rlast;
    wire        m1_rvalid;
    reg         m1_rready;

    // Master 2
    reg  [31:0] m2_awaddr;
    reg  [3:0]  m2_awid;
    reg  [7:0]  m2_awlen;
    reg  [2:0]  m2_awsize;
    reg  [1:0]  m2_awburst;
    reg         m2_awvalid;
    wire        m2_awready;
    reg  [31:0] m2_wdata;
    reg  [3:0]  m2_wstrb;
    reg         m2_wlast;
    reg         m2_wvalid;
    wire        m2_wready;
    wire [3:0]  m2_bid;
    wire [1:0]  m2_bresp;
    wire        m2_bvalid;
    reg         m2_bready;
    reg  [31:0] m2_araddr;
    reg  [3:0]  m2_arid;
    reg  [7:0]  m2_arlen;
    reg  [2:0]  m2_arsize;
    reg  [1:0]  m2_arburst;
    reg         m2_arvalid;
    wire        m2_arready;
    wire [31:0] m2_rdata;
    wire [3:0]  m2_rid;
    wire [1:0]  m2_rresp;
    wire        m2_rlast;
    wire        m2_rvalid;
    reg         m2_rready;

    // Peripheral I/O
    reg         uart_rx_ext;
    reg         uart_loopback;
    wire        uart_rx_pin;
    wire        uart_tx;

    wire        spi_sclk;
    wire        spi_mosi;
    reg         spi_miso;
    wire        spi_cs_n;

    tri1        i2c_scl;
    tri1        i2c_sda;
    reg         i2c_slave_ack_low;

    reg  [31:0] gpio_i;
    wire [31:0] gpio_o;
    wire [31:0] gpio_oe;

    wire        gpio_irq;
    wire        timer_irq;
    wire        pwm_out;
    wire        decode_error;

    assign uart_rx_pin = uart_loopback ? uart_tx : uart_rx_ext;
    assign i2c_sda     = i2c_slave_ack_low ? 1'b0 : 1'bz;

    axi4_system_top dut (
        .clk          (clk),
        .resetn       (resetn),
        .m0_awaddr    (m0_awaddr),
        .m0_awid      (m0_awid),
        .m0_awlen     (m0_awlen),
        .m0_awsize    (m0_awsize),
        .m0_awburst   (m0_awburst),
        .m0_awvalid   (m0_awvalid),
        .m0_awready   (m0_awready),
        .m0_wdata     (m0_wdata),
        .m0_wstrb     (m0_wstrb),
        .m0_wlast     (m0_wlast),
        .m0_wvalid    (m0_wvalid),
        .m0_wready    (m0_wready),
        .m0_bid       (m0_bid),
        .m0_bresp     (m0_bresp),
        .m0_bvalid    (m0_bvalid),
        .m0_bready    (m0_bready),
        .m0_araddr    (m0_araddr),
        .m0_arid      (m0_arid),
        .m0_arlen     (m0_arlen),
        .m0_arsize    (m0_arsize),
        .m0_arburst   (m0_arburst),
        .m0_arvalid   (m0_arvalid),
        .m0_arready   (m0_arready),
        .m0_rdata     (m0_rdata),
        .m0_rid       (m0_rid),
        .m0_rresp     (m0_rresp),
        .m0_rlast     (m0_rlast),
        .m0_rvalid    (m0_rvalid),
        .m0_rready    (m0_rready),

        .m1_awaddr    (m1_awaddr),
        .m1_awid      (m1_awid),
        .m1_awlen     (m1_awlen),
        .m1_awsize    (m1_awsize),
        .m1_awburst   (m1_awburst),
        .m1_awvalid   (m1_awvalid),
        .m1_awready   (m1_awready),
        .m1_wdata     (m1_wdata),
        .m1_wstrb     (m1_wstrb),
        .m1_wlast     (m1_wlast),
        .m1_wvalid    (m1_wvalid),
        .m1_wready    (m1_wready),
        .m1_bid       (m1_bid),
        .m1_bresp     (m1_bresp),
        .m1_bvalid    (m1_bvalid),
        .m1_bready    (m1_bready),
        .m1_araddr    (m1_araddr),
        .m1_arid      (m1_arid),
        .m1_arlen     (m1_arlen),
        .m1_arsize    (m1_arsize),
        .m1_arburst   (m1_arburst),
        .m1_arvalid   (m1_arvalid),
        .m1_arready   (m1_arready),
        .m1_rdata     (m1_rdata),
        .m1_rid       (m1_rid),
        .m1_rresp     (m1_rresp),
        .m1_rlast     (m1_rlast),
        .m1_rvalid    (m1_rvalid),
        .m1_rready    (m1_rready),

        .m2_awaddr    (m2_awaddr),
        .m2_awid      (m2_awid),
        .m2_awlen     (m2_awlen),
        .m2_awsize    (m2_awsize),
        .m2_awburst   (m2_awburst),
        .m2_awvalid   (m2_awvalid),
        .m2_awready   (m2_awready),
        .m2_wdata     (m2_wdata),
        .m2_wstrb     (m2_wstrb),
        .m2_wlast     (m2_wlast),
        .m2_wvalid    (m2_wvalid),
        .m2_wready    (m2_wready),
        .m2_bid       (m2_bid),
        .m2_bresp     (m2_bresp),
        .m2_bvalid    (m2_bvalid),
        .m2_bready    (m2_bready),
        .m2_araddr    (m2_araddr),
        .m2_arid      (m2_arid),
        .m2_arlen     (m2_arlen),
        .m2_arsize    (m2_arsize),
        .m2_arburst   (m2_arburst),
        .m2_arvalid   (m2_arvalid),
        .m2_arready   (m2_arready),
        .m2_rdata     (m2_rdata),
        .m2_rid       (m2_rid),
        .m2_rresp     (m2_rresp),
        .m2_rlast     (m2_rlast),
        .m2_rvalid    (m2_rvalid),
        .m2_rready    (m2_rready),

        .uart_rx      (uart_rx_pin),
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
        .pwm_out      (pwm_out),
        .decode_error (decode_error)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer pass_cnt;
    integer fail_cnt;

    task check_eq;
        input [255:0] name;
        input [31:0]  actual;
        input [31:0]  expected;
        begin
            if (actual === expected) begin
                pass_cnt = pass_cnt + 1;
                $display("PASS: %0s (0x%08h)", name, actual);
            end
            else begin
                fail_cnt = fail_cnt + 1;
                $display("FAIL: %0s | expected=0x%08h actual=0x%08h", name, expected, actual);
            end
        end
    endtask

    task init_signals;
        begin
            resetn = 1'b0;
            m0_awaddr = 0; m0_awid = 0; m0_awlen = 0; m0_awsize = 3'b010; m0_awburst = 2'b01; m0_awvalid = 0;
            m0_wdata = 0;  m0_wstrb = 4'hF; m0_wlast = 1; m0_wvalid = 0; m0_bready = 1;
            m0_araddr = 0; m0_arid = 0; m0_arlen = 0; m0_arsize = 3'b010; m0_arburst = 2'b01; m0_arvalid = 0; m0_rready = 1;

            m1_awaddr = 0; m1_awid = 0; m1_awlen = 0; m1_awsize = 3'b010; m1_awburst = 2'b01; m1_awvalid = 0;
            m1_wdata = 0;  m1_wstrb = 4'hF; m1_wlast = 1; m1_wvalid = 0; m1_bready = 1;
            m1_araddr = 0; m1_arid = 0; m1_arlen = 0; m1_arsize = 3'b010; m1_arburst = 2'b01; m1_arvalid = 0; m1_rready = 1;

            m2_awaddr = 0; m2_awid = 0; m2_awlen = 0; m2_awsize = 3'b010; m2_awburst = 2'b01; m2_awvalid = 0;
            m2_wdata = 0;  m2_wstrb = 4'hF; m2_wlast = 1; m2_wvalid = 0; m2_bready = 1;
            m2_araddr = 0; m2_arid = 0; m2_arlen = 0; m2_arsize = 3'b010; m2_arburst = 2'b01; m2_arvalid = 0; m2_rready = 1;

            uart_rx_ext = 1'b1;
            uart_loopback = 1'b0;
            spi_miso = 1'b0;
            i2c_slave_ack_low = 1'b0;
            gpio_i = 32'h0;
        end
    endtask

    // Generic single-beat AXI write for Master 0/1/2
    task axi_write_m;
        input integer master;
        input [31:0]  addr;
        input [31:0]  data;
        input [3:0]   id;
        input [3:0]   strb;
        output [1:0]  resp;
        output [3:0]  bid_out;
        integer tmo;
        reg aw_ok, w_ok;
        begin
            aw_ok = 0; w_ok = 0; resp = 2'bxx; bid_out = 4'hx;
            @(negedge clk);
            case (master)
                0: begin m0_awaddr = addr; m0_awid = id; m0_awlen = 0; m0_awsize = 3'b010; m0_awburst = 2'b01; m0_awvalid = 1;
                         m0_wdata = data; m0_wstrb = strb; m0_wlast = 1; m0_wvalid = 1; end
                1: begin m1_awaddr = addr; m1_awid = id; m1_awlen = 0; m1_awsize = 3'b010; m1_awburst = 2'b01; m1_awvalid = 1;
                         m1_wdata = data; m1_wstrb = strb; m1_wlast = 1; m1_wvalid = 1; end
                2: begin m2_awaddr = addr; m2_awid = id; m2_awlen = 0; m2_awsize = 3'b010; m2_awburst = 2'b01; m2_awvalid = 1;
                         m2_wdata = data; m2_wstrb = strb; m2_wlast = 1; m2_wvalid = 1; end
            endcase

            tmo = 0;
            while ((!aw_ok || !w_ok) && tmo < 100) begin
                @(posedge clk);
                case (master)
                    0: begin
                        if (m0_awvalid && m0_awready) begin aw_ok = 1; @(negedge clk); m0_awvalid = 0; end
                        if (m0_wvalid  && m0_wready)  begin w_ok  = 1; @(negedge clk); m0_wvalid  = 0; end
                    end
                    1: begin
                        if (m1_awvalid && m1_awready) begin aw_ok = 1; @(negedge clk); m1_awvalid = 0; end
                        if (m1_wvalid  && m1_wready)  begin w_ok  = 1; @(negedge clk); m1_wvalid  = 0; end
                    end
                    2: begin
                        if (m2_awvalid && m2_awready) begin aw_ok = 1; @(negedge clk); m2_awvalid = 0; end
                        if (m2_wvalid  && m2_wready)  begin w_ok  = 1; @(negedge clk); m2_wvalid  = 0; end
                    end
                endcase
                tmo = tmo + 1;
            end

            tmo = 0;
            while (tmo < 100) begin
                @(posedge clk);
                if (master == 0 && m0_bvalid && m0_bready) begin resp = m0_bresp; bid_out = m0_bid; tmo = 999; end
                else if (master == 1 && m1_bvalid && m1_bready) begin resp = m1_bresp; bid_out = m1_bid; tmo = 999; end
                else if (master == 2 && m2_bvalid && m2_bready) begin resp = m2_bresp; bid_out = m2_bid; tmo = 999; end
                else tmo = tmo + 1;
            end
            @(negedge clk);
        end
    endtask

    // Generic single-beat AXI read for Master 0/1/2
    task axi_read_m;
        input integer master;
        input [31:0]  addr;
        input [3:0]   id;
        output [31:0] data;
        output [1:0]  resp;
        output [3:0]  rid_out;
        integer tmo;
        reg ar_ok;
        begin
            ar_ok = 0; data = 32'hxxxx_xxxx; resp = 2'bxx; rid_out = 4'hx;
            @(negedge clk);
            case (master)
                0: begin m0_araddr = addr; m0_arid = id; m0_arlen = 0; m0_arsize = 3'b010; m0_arburst = 2'b01; m0_arvalid = 1; end
                1: begin m1_araddr = addr; m1_arid = id; m1_arlen = 0; m1_arsize = 3'b010; m1_arburst = 2'b01; m1_arvalid = 1; end
                2: begin m2_araddr = addr; m2_arid = id; m2_arlen = 0; m2_arsize = 3'b010; m2_arburst = 2'b01; m2_arvalid = 1; end
            endcase

            tmo = 0;
            while (!ar_ok && tmo < 100) begin
                @(posedge clk);
                case (master)
                    0: if (m0_arvalid && m0_arready) begin ar_ok = 1; @(negedge clk); m0_arvalid = 0; end
                    1: if (m1_arvalid && m1_arready) begin ar_ok = 1; @(negedge clk); m1_arvalid = 0; end
                    2: if (m2_arvalid && m2_arready) begin ar_ok = 1; @(negedge clk); m2_arvalid = 0; end
                endcase
                tmo = tmo + 1;
            end

            tmo = 0;
            while (tmo < 100) begin
                @(posedge clk);
                if (master == 0 && m0_rvalid && m0_rready) begin data = m0_rdata; resp = m0_rresp; rid_out = m0_rid; tmo = 999; end
                else if (master == 1 && m1_rvalid && m1_rready) begin data = m1_rdata; resp = m1_rresp; rid_out = m1_rid; tmo = 999; end
                else if (master == 2 && m2_rvalid && m2_rready) begin data = m2_rdata; resp = m2_rresp; rid_out = m2_rid; tmo = 999; end
                else tmo = tmo + 1;
            end
            @(negedge clk);
        end
    endtask

    reg [31:0] rd_val;
    reg [1:0]  resp_val;
    reg [3:0]  id_val;
    reg [31:0] burst_wdata [0:2];
    reg [31:0] burst_rdata [0:2];
    reg [1:0]  burst_rresp [0:2];
    reg        burst_rlast [0:2];
    integer    i, tmo;

    initial begin
        pass_cnt = 0;
        fail_cnt = 0;
        init_signals();

        repeat (5) @(posedge clk);
        @(negedge clk);
        resetn = 1'b1;
        repeat (3) @(posedge clk);

        $display("\n=== TEST GROUP 1: ALL 3 MASTERS ACROSS ALL 6 SLAVES ===");
        axi_write_m(0, 32'h00000004, 32'h00000018, 4'hA, 4'hF, resp_val, id_val);
        check_eq("M0 write UART BAUD_DIV BRESP", {30'b0, resp_val}, 32'd0);
        check_eq("M0 write UART BAUD_DIV BID",   {28'b0, id_val},   32'hA);

        axi_write_m(1, 32'h00010004, 32'h00000006, 4'h5, 4'hF, resp_val, id_val);
        check_eq("M1 write SPI CLKDIV BRESP", {30'b0, resp_val}, 32'd0);
        check_eq("M1 write SPI CLKDIV BID",   {28'b0, id_val},   32'h5);

        axi_write_m(2, 32'h00020004, 32'h0000002A, 4'hC, 4'hF, resp_val, id_val);
        check_eq("M2 write I2C SLAVE_ADDR BRESP", {30'b0, resp_val}, 32'd0);
        check_eq("M2 write I2C SLAVE_ADDR BID",   {28'b0, id_val},   32'hC);

        axi_read_m(2, 32'h00000004, 4'h3, rd_val, resp_val, id_val);
        check_eq("M2 read UART BAUD_DIV", rd_val, 32'h00000018);
        check_eq("M2 read UART BAUD_DIV RID", {28'b0, id_val}, 32'h3);

        axi_read_m(0, 32'h00010004, 4'h7, rd_val, resp_val, id_val);
        check_eq("M0 read SPI CLKDIV", rd_val, 32'h00000006);

        axi_read_m(1, 32'h00020004, 4'h9, rd_val, resp_val, id_val);
        check_eq("M1 read I2C SLAVE_ADDR", rd_val, 32'h0000002A);

        $display("\n=== TEST GROUP 2: AXI4 MULTI-BEAT INCR BURSTS (AWLEN=2, ARLEN=2) ===");
        burst_wdata[0] = 32'h00000000; // PWM CTRL = 0
        burst_wdata[1] = 32'h00000064; // PWM PERIOD = 100
        burst_wdata[2] = 32'h00000028; // PWM DUTY = 40

        @(negedge clk);
        m1_awaddr  = 32'h00050000;
        m1_awid    = 4'hE;
        m1_awlen   = 8'd2;
        m1_awsize  = 3'b010;
        m1_awburst = 2'b01;
        m1_awvalid = 1'b1;

        // Wait AW handshake
        tmo = 0;
        while (!(m1_awvalid && m1_awready) && tmo < 50) begin @(posedge clk); tmo = tmo + 1; end
        @(negedge clk); m1_awvalid = 1'b0;

        // Send 3 beats cleanly
        for (i = 0; i < 3; i = i + 1) begin
            m1_wdata  = burst_wdata[i];
            m1_wstrb  = 4'hF;
            m1_wlast  = (i == 2);
            m1_wvalid = 1'b1;
            tmo = 0;
            while (tmo < 50) begin
                @(posedge clk);
                if (m1_wvalid && m1_wready) tmo = 999;
                else tmo = tmo + 1;
            end
            @(negedge clk);
            m1_wvalid = 1'b0;
        end
        m1_wlast = 1'b1;

        tmo = 0;
        while (!m1_bvalid && tmo < 100) begin @(posedge clk); tmo = tmo + 1; end
        check_eq("M1 3-beat INCR write BRESP", {30'b0, m1_bresp}, 32'd0);
        check_eq("M1 3-beat INCR write BID",   {28'b0, m1_bid},   32'hE);
        @(negedge clk);

        // 3-beat INCR read burst from PWM
        @(negedge clk);
        m2_araddr  = 32'h00050000;
        m2_arid    = 4'hB;
        m2_arlen   = 8'd2;
        m2_arsize  = 3'b010;
        m2_arburst = 2'b01;
        m2_arvalid = 1'b1;
        tmo = 0;
        while (!(m2_arvalid && m2_arready) && tmo < 50) begin @(posedge clk); tmo = tmo + 1; end
        @(negedge clk); m2_arvalid = 1'b0;

        for (i = 0; i < 3; i = i + 1) begin
            tmo = 0;
            while (!m2_rvalid && tmo < 100) begin @(posedge clk); tmo = tmo + 1; end
            burst_rdata[i] = m2_rdata;
            burst_rresp[i] = m2_rresp;
            burst_rlast[i] = m2_rlast;
            @(negedge clk);
        end
        check_eq("M2 3-beat INCR read beat 0 (CTRL)",   burst_rdata[0], 32'h00000000);
        check_eq("M2 3-beat INCR read beat 1 (PERIOD)", burst_rdata[1], 32'h00000064);
        check_eq("M2 3-beat INCR read beat 2 (DUTY)",   burst_rdata[2], 32'h00000028);
        check_eq("M2 3-beat INCR RLAST beat 0..2", {29'b0, burst_rlast[2], burst_rlast[1], burst_rlast[0]}, 32'b100);

        $display("\n=== TEST GROUP 3: SIMULTANEOUS MULTI-MASTER CONTENTION ===");
        @(negedge clk);
        m0_awaddr = 32'h00030000; m0_awid = 4'h1; m0_awlen = 0; m0_awvalid = 1;
        m0_wdata  = 32'h0000FFFF; m0_wstrb = 4'hF; m0_wlast = 1; m0_wvalid = 1;

        m1_awaddr = 32'h00040004; m1_awid = 4'h2; m1_awlen = 0; m1_awvalid = 1;
        m1_wdata  = 32'h00001234; m1_wstrb = 4'hF; m1_wlast = 1; m1_wvalid = 1;

        m2_awaddr = 32'h00050004; m2_awid = 4'h3; m2_awlen = 0; m2_awvalid = 1;
        m2_wdata  = 32'h00000050; m2_wstrb = 4'hF; m2_wlast = 1; m2_wvalid = 1;

        begin : multi_aw_wait
            reg [2:0] b_done_vec;
            b_done_vec = 3'b000;
            tmo = 0;
            while ((b_done_vec != 3'b111) && tmo < 200) begin
                @(posedge clk);
                if (m0_bvalid && m0_bready) b_done_vec[0] = 1;
                if (m1_bvalid && m1_bready) b_done_vec[1] = 1;
                if (m2_bvalid && m2_bready) b_done_vec[2] = 1;
                if (m0_awvalid && m0_awready) m0_awvalid <= 0;
                if (m1_awvalid && m1_awready) m1_awvalid <= 0;
                if (m2_awvalid && m2_awready) m2_awvalid <= 0;
                if (m0_wvalid  && m0_wready)  m0_wvalid  <= 0;
                if (m1_wvalid  && m1_wready)  m1_wvalid  <= 0;
                if (m2_wvalid  && m2_wready)  m2_wvalid  <= 0;
                tmo = tmo + 1;
            end
            check_eq("All 3 contending writes completed", {29'b0, b_done_vec}, 32'b111);
        end

        axi_read_m(0, 32'h00030000, 4'h1, rd_val, resp_val, id_val);
        check_eq("Contention verify GPIO_DIR",   rd_val, 32'h0000FFFF);
        axi_read_m(1, 32'h00040004, 4'h2, rd_val, resp_val, id_val);
        check_eq("Contention verify TIMER_LOAD", rd_val, 32'h00001234);
        axi_read_m(2, 32'h00050004, 4'h3, rd_val, resp_val, id_val);
        check_eq("Contention verify PWM_PERIOD", rd_val, 32'h00000050);

        $display("\n=== TEST GROUP 4: SLVERR PROPAGATION ACROSS ALL 6 SLAVES & UNMAPPED ===");
        axi_write_m(0, 32'h00060000, 32'hDEAD0001, 4'h1, 4'hF, resp_val, id_val);
        check_eq("Unmapped write SLVERR", {30'b0, resp_val}, 32'd2);

        axi_read_m(0, 32'h00060000, 4'h1, rd_val, resp_val, id_val);
        check_eq("Unmapped read SLVERR", {30'b0, resp_val}, 32'd2);

        // UART PSLVERR: zero baud_div + invalid read
        axi_write_m(0, 32'h00000004, 32'h00000000, 4'h2, 4'hF, resp_val, id_val);
        check_eq("UART zero BAUD_DIV SLVERR", {30'b0, resp_val}, 32'd2);
        axi_read_m(0, 32'h000000FC, 4'h2, rd_val, resp_val, id_val);
        check_eq("UART invalid read SLVERR", {30'b0, resp_val}, 32'd2);

        // SPI PSLVERR: zero clkdiv + invalid read
        axi_write_m(1, 32'h00010004, 32'h00000000, 4'h3, 4'hF, resp_val, id_val);
        check_eq("SPI zero CLKDIV SLVERR", {30'b0, resp_val}, 32'd2);
        axi_read_m(1, 32'h000100FC, 4'h3, rd_val, resp_val, id_val);
        check_eq("SPI invalid read SLVERR", {30'b0, resp_val}, 32'd2);

        // I2C PSLVERR: invalid slave addr > 0x7F
        axi_write_m(2, 32'h00020004, 32'h00000080, 4'h4, 4'hF, resp_val, id_val);
        check_eq("I2C invalid SLAVE_ADDR SLVERR", {30'b0, resp_val}, 32'd2);

        // GPIO PSLVERR: write read-only GPIO_IN
        axi_write_m(0, 32'h00030008, 32'h12345678, 4'h5, 4'hF, resp_val, id_val);
        check_eq("GPIO write RO GPIO_IN SLVERR", {30'b0, resp_val}, 32'd2);

        // TIMER PSLVERR: write read-only COUNT
        axi_write_m(1, 32'h00040008, 32'h12345678, 4'h6, 4'hF, resp_val, id_val);
        check_eq("TIMER write RO COUNT SLVERR", {30'b0, resp_val}, 32'd2);

        // PWM PSLVERR: write read-only COUNT
        axi_write_m(2, 32'h0005000C, 32'h12345678, 4'h7, 4'hF, resp_val, id_val);
        check_eq("PWM write RO COUNT SLVERR", {30'b0, resp_val}, 32'd2);

        $display("\n=== TEST GROUP 5: BYTE STROBES & BACKPRESSURE ===");
        axi_write_m(0, 32'h00040004, 32'h11223344, 4'h1, 4'hF, resp_val, id_val);
        axi_write_m(0, 32'h00040004, 32'h00AA0000, 4'h1, 4'b0100, resp_val, id_val);
        axi_read_m(0, 32'h00040004, 4'h1, rd_val, resp_val, id_val);
        check_eq("TIMER LOAD byte strobe 0100", rd_val, 32'h11AA3344);

        // BREADY backpressure
        @(negedge clk);
        m0_bready = 1'b0;
        m0_awaddr = 32'h00030004; m0_awid = 4'h9; m0_awlen = 0; m0_awvalid = 1;
        m0_wdata  = 32'hCAFEBABE; m0_wstrb = 4'hF; m0_wlast = 1; m0_wvalid = 1;
        tmo = 0;
        while ((m0_awvalid || m0_wvalid) && tmo < 50) begin
            @(posedge clk);
            if (m0_awvalid && m0_awready) begin @(negedge clk); m0_awvalid = 0; end
            if (m0_wvalid  && m0_wready)  begin @(negedge clk); m0_wvalid  = 0; end
            tmo = tmo + 1;
        end
        tmo = 0;
        while (!m0_bvalid && tmo < 50) begin @(posedge clk); tmo = tmo + 1; end
        repeat (3) @(posedge clk);
        check_eq("BVALID held high during BREADY=0", {31'b0, m0_bvalid}, 32'd1);
        @(negedge clk); m0_bready = 1'b1;
        @(posedge clk);
        @(negedge clk);

        $display("\n=== TEST GROUP 6: FUNCTIONAL PERIPHERAL TESTS OVER AXI4 ===");
        // UART loopback TX -> RX
        uart_loopback = 1'b1;
        axi_write_m(0, 32'h00000004, 32'd4, 4'h1, 4'hF, resp_val, id_val); // BAUD_DIV=4
        axi_write_m(0, 32'h00000000, 32'd7, 4'h1, 4'hF, resp_val, id_val); // enable + tx + rx
        axi_write_m(0, 32'h0000000C, 32'h0000005A, 4'h1, 4'hF, resp_val, id_val); // TXDATA=0x5A
        repeat (80) @(posedge clk);
        axi_read_m(0, 32'h00000008, 4'h1, rd_val, resp_val, id_val); // STATUS
        check_eq("UART RX valid after loopback", {31'b0, rd_val[1]}, 32'd1);
        axi_read_m(0, 32'h00000010, 4'h1, rd_val, resp_val, id_val); // RXDATA
        check_eq("UART RXDATA loopback == 0x5A", rd_val, 32'h0000005A);
        uart_loopback = 1'b0;

        // Timer one-shot IRQ
        axi_write_m(1, 32'h00040004, 32'd4, 4'h2, 4'hF, resp_val, id_val); // LOAD=4
        axi_write_m(1, 32'h00040010, 32'd1, 4'h2, 4'hF, resp_val, id_val); // IRQ_EN=1
        axi_write_m(1, 32'h00040000, 32'd1, 4'h2, 4'hF, resp_val, id_val); // CTRL enable one-shot
        repeat (10) @(posedge clk);
        check_eq("TIMER IRQ asserted", {31'b0, timer_irq}, 32'd1);
        axi_write_m(1, 32'h0004000C, 32'd1, 4'h2, 4'hF, resp_val, id_val); // W1C STATUS
        check_eq("TIMER IRQ cleared", {31'b0, timer_irq}, 32'd0);

        // GPIO input change IRQ
        axi_write_m(2, 32'h0003000C, 32'h00000001, 4'h3, 4'hF, resp_val, id_val); // IRQ_EN bit 0
        gpio_i = 32'h00000001;
        repeat (5) @(posedge clk);
        check_eq("GPIO IRQ asserted on input toggle", {31'b0, gpio_irq}, 32'd1);
        axi_write_m(2, 32'h00030010, 32'h00000001, 4'h3, 4'hF, resp_val, id_val); // W1C
        check_eq("GPIO IRQ cleared", {31'b0, gpio_irq}, 32'd0);

        $display("\n=================================================");
        $display("COMPREHENSIVE SUMMARY: PASSED=%0d FAILED=%0d", pass_cnt, fail_cnt);
        if (fail_cnt == 0)
            $display("ALL COMPREHENSIVE TESTS PASSED");
        else
            $display("COMPREHENSIVE TESTS FAILED");
        $display("=================================================");
        $finish;
    end

    initial begin
        #500000;
        $display("ERROR: GLOBAL TIMEOUT");
        $finish;
    end

endmodule
