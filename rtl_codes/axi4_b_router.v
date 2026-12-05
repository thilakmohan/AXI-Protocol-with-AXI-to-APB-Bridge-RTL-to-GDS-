`timescale 1ns/1ps


module axi4_b_router (
    input  wire [5:0] s_bid,
    input  wire [1:0] s_bresp,
    input  wire       s_bvalid,
    output reg        s_bready,

    input  wire [2:0] m_bready,

    output reg [11:0] m_bid,
    output reg [5:0]  m_bresp,
    output reg [2:0]  m_bvalid
);

    always @(*) begin
        // Default outputs
        s_bready = 1'b0;
        m_bid    = 12'b0;
        m_bresp  = 6'b0;
        m_bvalid = 3'b000;

        case (s_bid[5:4])

            // Master 0: tag 00
            2'b00: begin
                m_bid[3:0]   = s_bid[3:0];
                m_bresp[1:0] = s_bresp;
                m_bvalid[0] = s_bvalid;
                s_bready     = m_bready[0];
            end

            // Master 1: tag 01
            2'b01: begin
                m_bid[7:4]   = s_bid[3:0];
                m_bresp[3:2] = s_bresp;
                m_bvalid[1] = s_bvalid;
                s_bready     = m_bready[1];
            end

            // Master 2: tag 10
            2'b10: begin
                m_bid[11:8]  = s_bid[3:0];
                m_bresp[5:4] = s_bresp;
                m_bvalid[2] = s_bvalid;
                s_bready     = m_bready[2];
            end

            // Reserved tag 11
            default: begin
                s_bready = 1'b0;
            end

        endcase
    end

endmodule
