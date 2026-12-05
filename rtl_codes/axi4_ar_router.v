`timescale 1ns/1ps

module axi4_ar_router (

    input  wire         clk,
    input  wire         resetn,

    // Three masters' AR channel inputs
    input  wire [95:0]  m_araddr,
    input  wire [11:0]  m_arid,
    input  wire [23:0]  m_arlen,
    input  wire [8:0]   m_arsize,
    input  wire [5:0]   m_arburst,
    input  wire [2:0]   m_arlock,
    input  wire [11:0]  m_arcache,
    input  wire [8:0]   m_arprot,
    input  wire [2:0]   m_arvalid,

    output reg  [2:0]   m_arready,

    // Downstream slave AR channel outputs
    output reg  [31:0]  s_araddr,
    output reg  [5:0]   s_arid,
    output reg  [7:0]   s_arlen,
    output reg  [2:0]   s_arsize,
    output reg  [1:0]   s_arburst,
    output reg          s_arlock,
    output reg  [3:0]   s_arcache,
    output reg  [2:0]   s_arprot,
    output wire         s_arvalid,
    input  wire         s_arready

);

    wire [2:0] grant;
    wire       grant_done;

    // Round-robin arbitration
    axi4_rr_arbiter u_ar_arbiter (
        .clk        (clk),
        .resetn     (resetn),
        .req        (m_arvalid),
        .grant_done (grant_done),
        .grant      (grant)
    );

    // Forward the selected master's AR information.
    always @(*) begin

        s_araddr  = 32'b0;
        s_arid    = 6'b0;
        s_arlen   = 8'b0;
        s_arsize  = 3'b0;
        s_arburst = 2'b0;
        s_arlock  = 1'b0;
        s_arcache = 4'b0;
        s_arprot  = 3'b0;

        m_arready = 3'b000;

        case (grant)

            3'b001: begin
                s_araddr  = m_araddr[31:0];
                s_arid    = {2'b00, m_arid[3:0]};
                s_arlen   = m_arlen[7:0];
                s_arsize  = m_arsize[2:0];
                s_arburst = m_arburst[1:0];
                s_arlock  = m_arlock[0];
                s_arcache = m_arcache[3:0];
                s_arprot  = m_arprot[2:0];

                m_arready[0] = s_arready;
            end

            3'b010: begin
                s_araddr  = m_araddr[63:32];
                s_arid    = {2'b01, m_arid[7:4]};
                s_arlen   = m_arlen[15:8];
                s_arsize  = m_arsize[5:3];
                s_arburst = m_arburst[3:2];
                s_arlock  = m_arlock[1];
                s_arcache = m_arcache[7:4];
                s_arprot  = m_arprot[5:3];

                m_arready[1] = s_arready;
            end

            3'b100: begin
                s_araddr  = m_araddr[95:64];
                s_arid    = {2'b10, m_arid[11:8]};
                s_arlen   = m_arlen[23:16];
                s_arsize  = m_arsize[8:6];
                s_arburst = m_arburst[5:4];
                s_arlock  = m_arlock[2];
                s_arcache = m_arcache[11:8];
                s_arprot  = m_arprot[8:6];

                m_arready[2] = s_arready;
            end

            default: begin
                // No master selected.
            end

        endcase

    end

    // Downstream ARVALID comes from the selected master.
    assign s_arvalid = |(grant & m_arvalid);

    // Complete arbitration after the AR handshake.
    assign grant_done = s_arvalid && s_arready;

endmodule
