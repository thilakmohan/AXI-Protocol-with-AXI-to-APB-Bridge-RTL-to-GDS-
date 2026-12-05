`timescale 1ns/1ps

module axi4_aw_router (
    input wire clk,
    input wire resetn,
    input wire aw_enable,

    input wire [95:0] m_awaddr,
    input wire [11:0] m_awid,
    input wire [23:0] m_awlen,
    input wire [8:0] m_awsize,
    input wire [5:0] m_awburst,
    input wire [2:0] m_awlock,
    input wire [11:0] m_awcache,
    input wire [8:0] m_awprot,
    input wire [2:0] m_awvalid,
    output reg [2:0] m_awready,

    output reg [31:0] s_awaddr,
    output reg [5:0] s_awid,
    output reg [7:0] s_awlen,
    output reg [2:0] s_awsize,
    output reg [1:0] s_awburst,
    output reg s_awlock,
    output reg [3:0] s_awcache,
    output reg [2:0] s_awprot,
    output wire s_awvalid,
    input wire s_awready,

    output wire aw_accept,
    output wire [2:0] aw_owner
);

    wire [2:0] grant;
    wire [2:0] arb_req;
    wire grant_done;

    assign arb_req = m_awvalid & {3{aw_enable}};

    axi4_rr_arbiter u_aw_arbiter (
        .clk(clk),
        .resetn(resetn),
        .req(arb_req),
        .grant_done(grant_done),
        .grant(grant)
    );

    always @(*) begin
        s_awaddr  = 32'b0;
        s_awid    = 6'b0;
        s_awlen   = 8'b0;
        s_awsize  = 3'b0;
        s_awburst = 2'b0;
        s_awlock  = 1'b0;
        s_awcache = 4'b0;
        s_awprot  = 3'b0;
        m_awready = 3'b000;

        case (grant)
            3'b001: begin
                s_awaddr  = m_awaddr[31:0];
                s_awid    = {2'b00, m_awid[3:0]};
                s_awlen   = m_awlen[7:0];
                s_awsize  = m_awsize[2:0];
                s_awburst = m_awburst[1:0];
                s_awlock  = m_awlock[0];
                s_awcache = m_awcache[3:0];
                s_awprot  = m_awprot[2:0];
                m_awready[0] = aw_enable && s_awready;
            end

            3'b010: begin
                s_awaddr  = m_awaddr[63:32];
                s_awid    = {2'b01, m_awid[7:4]};
                s_awlen   = m_awlen[15:8];
                s_awsize  = m_awsize[5:3];
                s_awburst = m_awburst[3:2];
                s_awlock  = m_awlock[1];
                s_awcache = m_awcache[7:4];
                s_awprot  = m_awprot[5:3];
                m_awready[1] = aw_enable && s_awready;
            end

            3'b100: begin
                s_awaddr  = m_awaddr[95:64];
                s_awid    = {2'b10, m_awid[11:8]};
                s_awlen   = m_awlen[23:16];
                s_awsize  = m_awsize[8:6];
                s_awburst = m_awburst[5:4];
                s_awlock  = m_awlock[2];
                s_awcache = m_awcache[11:8];
                s_awprot  = m_awprot[8:6];
                m_awready[2] = aw_enable && s_awready;
            end

            default: begin
            end
        endcase
    end

    assign s_awvalid = aw_enable && |(grant & m_awvalid);
    assign grant_done = s_awvalid && s_awready;
    assign aw_accept = grant_done;
    assign aw_owner = grant;

endmodule
