

`timescale 1ns/1ps
module axi4_interconnect_3m (
    input wire clk,
    input wire resetn,

    // =====================================================
    // MASTER WRITE ADDRESS CHANNELS
    // Packed order: M0 in lowest bits, then M1, then M2
    // =====================================================
    input wire [95:0] m_awaddr,
    input wire [11:0] m_awid,
    input wire [23:0] m_awlen,
    input wire [8:0] m_awsize,
    input wire [5:0] m_awburst,
    input wire [2:0] m_awlock,
    input wire [11:0] m_awcache,
    input wire [8:0] m_awprot,
    input wire [2:0] m_awvalid,
    output wire [2:0] m_awready,

    // MASTER WRITE DATA CHANNELS
    input wire [95:0] m_wdata,
    input wire [11:0] m_wstrb,
    input wire [2:0] m_wlast,
    input wire [2:0] m_wvalid,
    output wire [2:0] m_wready,

    // MASTER WRITE RESPONSE CHANNELS
    output wire [11:0] m_bid,
    output wire [5:0] m_bresp,
    output wire [2:0] m_bvalid,
    input wire [2:0] m_bready,

    // MASTER READ ADDRESS CHANNELS
    input wire [95:0] m_araddr,
    input wire [11:0] m_arid,
    input wire [23:0] m_arlen,
    input wire [8:0] m_arsize,
    input wire [5:0] m_arburst,
    input wire [2:0] m_arlock,
    input wire [11:0] m_arcache,
    input wire [8:0] m_arprot,
    input wire [2:0] m_arvalid,
    output wire [2:0] m_arready,

    // MASTER READ DATA CHANNELS
    output wire [11:0] m_rid,
    output wire [95:0] m_rdata,
    output wire [5:0] m_rresp,
    output wire [2:0] m_rlast,
    output wire [2:0] m_rvalid,
    input wire [2:0] m_rready,

    // =====================================================
    // DOWNSTREAM SLAVE INTERFACE
    // =====================================================

    // Slave AW
    output wire [31:0] s_awaddr,
    output wire [5:0] s_awid,
    output wire [7:0] s_awlen,
    output wire [2:0] s_awsize,
    output wire [1:0] s_awburst,
    output wire s_awlock,
    output wire [3:0] s_awcache,
    output wire [2:0] s_awprot,
    output wire s_awvalid,
    input wire s_awready,

    // Slave W
    output wire [31:0] s_wdata,
    output wire [3:0] s_wstrb,
    output wire s_wlast,
    output wire s_wvalid,
    input wire s_wready,

    // Slave B
    input wire [5:0] s_bid,
    input wire [1:0] s_bresp,
    input wire s_bvalid,
    output wire s_bready,

    // Slave AR
    output wire [31:0] s_araddr,
    output wire [5:0] s_arid,
    output wire [7:0] s_arlen,
    output wire [2:0] s_arsize,
    output wire [1:0] s_arburst,
    output wire s_arlock,
    output wire [3:0] s_arcache,
    output wire [2:0] s_arprot,
    output wire s_arvalid,
    input wire s_arready,

    // Slave R
    input wire [5:0] s_rid,
    input wire [31:0] s_rdata,
    input wire [1:0] s_rresp,
    input wire s_rlast,
    input wire s_rvalid,
    output wire s_rready
);

    // Write ownership and gating
    wire aw_enable;
    wire aw_accept;
    wire [2:0] aw_owner;
    wire w_busy;

    assign aw_enable = ~w_busy;

    // =====================================================
    // WRITE ADDRESS ROUTER
    // =====================================================
    axi4_aw_router u_aw_router (
        .clk(clk),
        .resetn(resetn),
        .aw_enable(aw_enable),

        .m_awaddr(m_awaddr),
        .m_awid(m_awid),
        .m_awlen(m_awlen),
        .m_awsize(m_awsize),
        .m_awburst(m_awburst),
        .m_awlock(m_awlock),
        .m_awcache(m_awcache),
        .m_awprot(m_awprot),
        .m_awvalid(m_awvalid),
        .m_awready(m_awready),

        .s_awaddr(s_awaddr),
        .s_awid(s_awid),
        .s_awlen(s_awlen),
        .s_awsize(s_awsize),
        .s_awburst(s_awburst),
        .s_awlock(s_awlock),
        .s_awcache(s_awcache),
        .s_awprot(s_awprot),
        .s_awvalid(s_awvalid),
        .s_awready(s_awready),

        .aw_accept(aw_accept),
        .aw_owner(aw_owner)
    );

    // =====================================================
    // WRITE DATA ROUTER
    // =====================================================
    axi4_w_router u_w_router (
        .clk(clk),
        .resetn(resetn),
        .aw_accept(aw_accept),
        .aw_owner(aw_owner),
        .busy(w_busy),

        .m_wdata(m_wdata),
        .m_wstrb(m_wstrb),
        .m_wlast(m_wlast),
        .m_wvalid(m_wvalid),
        .m_wready(m_wready),

        .s_wdata(s_wdata),
        .s_wstrb(s_wstrb),
        .s_wlast(s_wlast),
        .s_wvalid(s_wvalid),
        .s_wready(s_wready)
    );

    // =====================================================
    // WRITE RESPONSE ROUTER
    // =====================================================
    axi4_b_router u_b_router (
        .s_bid(s_bid),
        .s_bresp(s_bresp),
        .s_bvalid(s_bvalid),
        .s_bready(s_bready),
        .m_bready(m_bready),
        .m_bid(m_bid),
        .m_bresp(m_bresp),
        .m_bvalid(m_bvalid)
    );

    // =====================================================
    // READ ADDRESS ROUTER
    // =====================================================
    axi4_ar_router u_ar_router (
        .clk(clk),
        .resetn(resetn),

        .m_araddr(m_araddr),
        .m_arid(m_arid),
        .m_arlen(m_arlen),
        .m_arsize(m_arsize),
        .m_arburst(m_arburst),
        .m_arlock(m_arlock),
        .m_arcache(m_arcache),
        .m_arprot(m_arprot),
        .m_arvalid(m_arvalid),
        .m_arready(m_arready),

        .s_araddr(s_araddr),
        .s_arid(s_arid),
        .s_arlen(s_arlen),
        .s_arsize(s_arsize),
        .s_arburst(s_arburst),
        .s_arlock(s_arlock),
        .s_arcache(s_arcache),
        .s_arprot(s_arprot),
        .s_arvalid(s_arvalid),
        .s_arready(s_arready)
    );

    // =====================================================
    // READ DATA ROUTER
    // =====================================================
    axi4_r_router u_r_router (
        .s_rid(s_rid),
        .s_rdata(s_rdata),
        .s_rresp(s_rresp),
        .s_rlast(s_rlast),
        .s_rvalid(s_rvalid),
        .s_rready(s_rready),

        .m_rready(m_rready),
        .m_rid(m_rid),
        .m_rdata(m_rdata),
        .m_rresp(m_rresp),
        .m_rlast(m_rlast),
        .m_rvalid(m_rvalid)
    );

endmodule
