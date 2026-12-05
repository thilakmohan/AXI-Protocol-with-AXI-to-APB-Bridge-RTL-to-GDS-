`timescale 1ns/1ps

module axi4_r_router (

    // Downstream slave read-data channel
    input  wire [5:0]  s_rid,
    input  wire [31:0] s_rdata,
    input  wire [1:0]  s_rresp,
    input  wire        s_rlast,
    input  wire        s_rvalid,
    output reg         s_rready,

    // Master read-data channel inputs
    input  wire [2:0]  m_rready,

    // Read responses to Master 0, Master 1, Master 2
    output reg  [11:0] m_rid,
    output reg  [95:0] m_rdata,
    output reg  [5:0]  m_rresp,
    output reg  [2:0]  m_rlast,
    output reg  [2:0]  m_rvalid

);

    always @(*) begin

        // Default outputs: no master selected
        s_rready = 1'b0;

        m_rid    = 12'b0;
        m_rdata  = 96'b0;
        m_rresp  = 6'b0;
        m_rlast  = 3'b0;
        m_rvalid = 3'b000;

        // Master tag is RID[5:4].
        case (s_rid[5:4])

            // Master 0: tag 00
            2'b00: begin

                m_rid[3:0]    = s_rid[3:0];
                m_rdata[31:0] = s_rdata;
                m_rresp[1:0]  = s_rresp;
                m_rlast[0]    = s_rlast;
                m_rvalid[0]   = s_rvalid;

                s_rready = m_rready[0];

            end

            // Master 1: tag 01
            2'b01: begin

                m_rid[7:4]     = s_rid[3:0];
                m_rdata[63:32] = s_rdata;
                m_rresp[3:2]   = s_rresp;
                m_rlast[1]     = s_rlast;
                m_rvalid[1]    = s_rvalid;

                s_rready = m_rready[1];

            end

            // Master 2: tag 10
            2'b10: begin

                m_rid[11:8]  = s_rid[3:0];
                m_rdata[95:64] = s_rdata;
                m_rresp[5:4]  = s_rresp;
                m_rlast[2]    = s_rlast;
                m_rvalid[2]   = s_rvalid;

                s_rready = m_rready[2];

            end

            // Tag 11 is reserved.
            default: begin
                s_rready = 1'b0;
            end

        endcase

    end

endmodule
