`timescale 1ns/1ps
module axi4_system_top (
    input wire clk,
    input wire resetn,

    // =====================================================
    // MASTER 0 AXI4 INTERFACE
    // =====================================================
    input wire [31:0] m0_awaddr,
    input wire [3:0]  m0_awid,
    input wire [7:0]  m0_awlen,
    input wire [2:0]  m0_awsize,
    input wire [1:0]  m0_awburst,
    input wire        m0_awvalid,
    output wire       m0_awready,

    input wire [31:0] m0_wdata,
    input wire [3:0]  m0_wstrb,
    input wire        m0_wlast,
    input wire        m0_wvalid,
    output wire       m0_wready,

    output wire [3:0] m0_bid,
    output wire [1:0] m0_bresp,
    output wire       m0_bvalid,
    input wire        m0_bready,

    input wire [31:0] m0_araddr,
    input wire [3:0]  m0_arid,
    input wire [7:0]  m0_arlen,
    input wire [2:0]  m0_arsize,
    input wire [1:0]  m0_arburst,
    input wire        m0_arvalid,
    output wire       m0_arready,

    output wire [31:0] m0_rdata,
    output wire [3:0]  m0_rid,
    output wire [1:0]  m0_rresp,
    output wire        m0_rlast,
    output wire        m0_rvalid,
    input wire         m0_rready,

    // =====================================================
    // MASTER 1 AXI4 INTERFACE
    // =====================================================
    input wire [31:0] m1_awaddr,
    input wire [3:0]  m1_awid,
    input wire [7:0]  m1_awlen,
    input wire [2:0]  m1_awsize,
    input wire [1:0]  m1_awburst,
    input wire        m1_awvalid,
    output wire       m1_awready,

    input wire [31:0] m1_wdata,
    input wire [3:0]  m1_wstrb,
    input wire        m1_wlast,
    input wire        m1_wvalid,
    output wire       m1_wready,

    output wire [3:0] m1_bid,
    output wire [1:0] m1_bresp,
    output wire       m1_bvalid,
    input wire        m1_bready,

    input wire [31:0] m1_araddr,
    input wire [3:0]  m1_arid,
    input wire [7:0]  m1_arlen,
    input wire [2:0]  m1_arsize,
    input wire [1:0]  m1_arburst,
    input wire        m1_arvalid,
    output wire       m1_arready,

    output wire [31:0] m1_rdata,
    output wire [3:0]  m1_rid,
    output wire [1:0]  m1_rresp,
    output wire        m1_rlast,
    output wire        m1_rvalid,
    input wire         m1_rready,

    // =====================================================
    // MASTER 2 AXI4 INTERFACE
    // =====================================================
    input wire [31:0] m2_awaddr,
    input wire [3:0]  m2_awid,
    input wire [7:0]  m2_awlen,
    input wire [2:0]  m2_awsize,
    input wire [1:0]  m2_awburst,
    input wire        m2_awvalid,
    output wire       m2_awready,

    input wire [31:0] m2_wdata,
    input wire [3:0]  m2_wstrb,
    input wire        m2_wlast,
    input wire        m2_wvalid,
    output wire       m2_wready,

    output wire [3:0] m2_bid,
    output wire [1:0] m2_bresp,
    output wire       m2_bvalid,
    input wire        m2_bready,

    input wire [31:0] m2_araddr,
    input wire [3:0]  m2_arid,
    input wire [7:0]  m2_arlen,
    input wire [2:0]  m2_arsize,
    input wire [1:0]  m2_arburst,
    input wire        m2_arvalid,
    output wire       m2_arready,

    output wire [31:0] m2_rdata,
    output wire [3:0]  m2_rid,
    output wire [1:0]  m2_rresp,
    output wire        m2_rlast,
    output wire        m2_rvalid,
    input wire         m2_rready,

    // =====================================================
    // EXTERNAL PERIPHERAL INTERFACES
    // =====================================================
    input wire uart_rx,
    output wire uart_tx,

    output wire spi_sclk,
    output wire spi_mosi,
    input wire  spi_miso,
    output wire spi_cs_n,

    inout wire i2c_scl,
    inout wire i2c_sda,

    input wire [31:0] gpio_i,
    output wire [31:0] gpio_o,
    output wire [31:0] gpio_oe,

    output wire gpio_irq,
    output wire timer_irq,
    output wire pwm_out,
    output wire decode_error
);

    // =====================================================
    // PACKED MASTER-TO-INTERCONNECT SIGNALS
    // Master 0 occupies the lowest slice.
    // =====================================================

    wire [95:0] m_awaddr;
    wire [11:0] m_awid;
    wire [23:0] m_awlen;
    wire [8:0]  m_awsize;
    wire [5:0]  m_awburst;
    wire [2:0]  m_awlock;
    wire [11:0] m_awcache;
    wire [8:0]  m_awprot;
    wire [2:0]  m_awvalid;
    wire [2:0]  m_awready;

    wire [95:0] m_wdata;
    wire [11:0] m_wstrb;
    wire [2:0]  m_wlast;
    wire [2:0]  m_wvalid;
    wire [2:0]  m_wready;

    wire [11:0] m_bid;
    wire [5:0]  m_bresp;
    wire [2:0]  m_bvalid;
    wire [2:0]  m_bready;

    wire [95:0] m_araddr;
    wire [11:0] m_arid;
    wire [23:0] m_arlen;
    wire [8:0]  m_arsize;
    wire [5:0]  m_arburst;
    wire [2:0]  m_arlock;
    wire [11:0] m_arcache;
    wire [8:0]  m_arprot;
    wire [2:0]  m_arvalid;
    wire [2:0]  m_arready;

    wire [11:0] m_rid;
    wire [95:0] m_rdata;
    wire [5:0]  m_rresp;
    wire [2:0]  m_rlast;
    wire [2:0]  m_rvalid;
    wire [2:0]  m_rready;

    // =====================================================
    // INTERCONNECT DOWNSTREAM AXI SIGNALS
    // =====================================================
    wire [31:0] s_awaddr;
    wire [5:0]  s_awid;
    wire [7:0]  s_awlen;
    wire [2:0]  s_awsize;
    wire [1:0]  s_awburst;
    wire        s_awlock;
    wire [3:0]  s_awcache;
    wire [2:0]  s_awprot;
    wire        s_awvalid;
    wire        s_awready;

    wire [31:0] s_wdata;
    wire [3:0]  s_wstrb;
    wire        s_wlast;
    wire        s_wvalid;
    wire        s_wready;

    wire [5:0]  s_bid;
    wire [1:0]  s_bresp;
    wire        s_bvalid;
    wire        s_bready;

    wire [31:0] s_araddr;
    wire [5:0]  s_arid;
    wire [7:0]  s_arlen;
    wire [2:0]  s_arsize;
    wire [1:0]  s_arburst;
    wire        s_arlock;
    wire [3:0]  s_arcache;
    wire [2:0]  s_arprot;
    wire        s_arvalid;
    wire        s_arready;

    wire [5:0]  s_rid;
    wire [31:0] s_rdata;
    wire [1:0]  s_rresp;
    wire        s_rlast;
    wire        s_rvalid;
    wire        s_rready;

    // =====================================================
    // PACK MASTER INPUTS
    // =====================================================

    assign m_awaddr  = {m2_awaddr, m1_awaddr, m0_awaddr};
    assign m_awid    = {m2_awid, m1_awid, m0_awid};
    assign m_awlen   = {m2_awlen, m1_awlen, m0_awlen};
    assign m_awsize = {
    m2_awsize,
    m1_awsize,
    m0_awsize
};
    assign m_awburst = {m2_awburst, m1_awburst, m0_awburst};

    assign m_awlock  = 3'b000;
    assign m_awcache = 12'b0;
    assign m_awprot  = 9'b0;

    assign m_awvalid = {m2_awvalid, m1_awvalid, m0_awvalid};

    assign m_wdata   = {m2_wdata, m1_wdata, m0_wdata};
    assign m_wstrb   = {m2_wstrb, m1_wstrb, m0_wstrb};
    assign m_wlast   = {m2_wlast, m1_wlast, m0_wlast};
    assign m_wvalid  = {m2_wvalid, m1_wvalid, m0_wvalid};

    assign m_bready  = {m2_bready, m1_bready, m0_bready};

    assign m_araddr  = {m2_araddr, m1_araddr, m0_araddr};
    assign m_arid    = {m2_arid, m1_arid, m0_arid};
    assign m_arlen   = {m2_arlen, m1_arlen, m0_arlen};
    assign m_arsize = {
    m2_arsize,
    m1_arsize,
    m0_arsize
};
    assign m_arburst = {m2_arburst, m1_arburst, m0_arburst};

    assign m_arlock  = 3'b000;
    assign m_arcache = 12'b0;
    assign m_arprot  = 9'b0;

    assign m_arvalid = {m2_arvalid, m1_arvalid, m0_arvalid};

    assign m_rready  = {m2_rready, m1_rready, m0_rready};

    // =====================================================
    // UNPACK MASTER OUTPUTS
    // =====================================================

    assign {m2_awready, m1_awready, m0_awready} = m_awready;
    assign {m2_wready,  m1_wready,  m0_wready}  = m_wready;

    assign {m2_bid, m1_bid, m0_bid} = m_bid;
    assign {m2_bresp, m1_bresp, m0_bresp} = m_bresp;
    assign {m2_bvalid, m1_bvalid, m0_bvalid} = m_bvalid;

    assign {m2_arready, m1_arready, m0_arready} = m_arready;

    assign {m2_rid, m1_rid, m0_rid} = m_rid;
    assign {m2_rdata, m1_rdata, m0_rdata} = m_rdata;
    assign {m2_rresp, m1_rresp, m0_rresp} = m_rresp;
    assign {m2_rlast, m1_rlast, m0_rlast} = m_rlast;
    assign {m2_rvalid, m1_rvalid, m0_rvalid} = m_rvalid;

    // =====================================================
    // 3-MASTER AXI4 INTERCONNECT
    // =====================================================
    axi4_interconnect_3m u_interconnect (
        .clk          (clk),
        .resetn       (resetn),

        .m_awaddr     (m_awaddr),
        .m_awid       (m_awid),
        .m_awlen      (m_awlen),
        .m_awsize     (m_awsize),
        .m_awburst    (m_awburst),
        .m_awlock     (m_awlock),
        .m_awcache    (m_awcache),
        .m_awprot     (m_awprot),
        .m_awvalid    (m_awvalid),
        .m_awready    (m_awready),

        .m_wdata      (m_wdata),
        .m_wstrb      (m_wstrb),
        .m_wlast      (m_wlast),
        .m_wvalid     (m_wvalid),
        .m_wready     (m_wready),

        .m_bid        (m_bid),
        .m_bresp      (m_bresp),
        .m_bvalid     (m_bvalid),
        .m_bready     (m_bready),

        .m_araddr     (m_araddr),
        .m_arid       (m_arid),
        .m_arlen      (m_arlen),
        .m_arsize     (m_arsize),
        .m_arburst    (m_arburst),
        .m_arlock     (m_arlock),
        .m_arcache    (m_arcache),
        .m_arprot     (m_arprot),
        .m_arvalid    (m_arvalid),
        .m_arready    (m_arready),

        .m_rid        (m_rid),
        .m_rdata      (m_rdata),
        .m_rresp      (m_rresp),
        .m_rlast      (m_rlast),
        .m_rvalid     (m_rvalid),
        .m_rready     (m_rready),

        .s_awaddr     (s_awaddr),
        .s_awid       (s_awid),
        .s_awlen      (s_awlen),
        .s_awsize     (s_awsize),
        .s_awburst    (s_awburst),
        .s_awlock     (s_awlock),
        .s_awcache    (s_awcache),
        .s_awprot     (s_awprot),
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
        .s_arlock     (s_arlock),
        .s_arcache    (s_arcache),
        .s_arprot     (s_arprot),
        .s_arvalid    (s_arvalid),
        .s_arready    (s_arready),

        .s_rid        (s_rid),
        .s_rdata      (s_rdata),
        .s_rresp      (s_rresp),
        .s_rlast      (s_rlast),
        .s_rvalid     (s_rvalid),
        .s_rready     (s_rready)
    );

    // =====================================================
    // PERIPHERAL SUBSYSTEM WRAPPER
    // =====================================================
    apb_peripherals_wrapper u_peripherals (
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
        .pwm_out      (pwm_out),
        .decode_error (decode_error)
    );

endmodule
