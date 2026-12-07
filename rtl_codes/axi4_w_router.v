
`timescale 1ns/1ps
module axi4_w_router (

    input  wire         clk,
    input  wire         resetn,

    // Pulse when a write address is accepted downstream
    input  wire         aw_accept,
    input  wire [2:0]   aw_owner,

    // Three masters' write-data channels
    input  wire [95:0]  m_wdata,
    input  wire [11:0]  m_wstrb,
    input  wire [2:0]   m_wlast,
    input  wire [2:0]   m_wvalid,
    output reg  [2:0]   m_wready,

    // Downstream slave write-data channel
    output reg  [31:0]  s_wdata,
    output reg  [3:0]   s_wstrb,
    output reg          s_wlast,
    output wire         s_wvalid,
    output wire busy,
    input  wire         s_wready

);

    reg [2:0] owner;
    reg       owner_valid;

    assign busy = owner_valid;

    // Capture the master that owns the accepted write.
    always @(posedge clk or negedge resetn) begin

        if (!resetn) begin
            owner       <= 3'b000;
            owner_valid <= 1'b0;
        end
        else begin

            if (!owner_valid && aw_accept) begin

                if ((aw_owner == 3'b001) ||
                    (aw_owner == 3'b010) ||
                    (aw_owner == 3'b100)) begin

                    owner       <= aw_owner;
                    owner_valid <= 1'b1;

                end

            end
            // Release ownership only after the final beat (WLAST)
            // of the active write burst is accepted.
            else if (owner_valid &&
                     s_wvalid && s_wready && s_wlast) begin

                owner       <= 3'b000;
                owner_valid <= 1'b0;

            end

        end

    end

    // Route write data only from the current owner.
    always @(*) begin

        s_wdata  = 32'b0;
        s_wstrb  = 4'b0000;
        s_wlast  = 1'b0;
        m_wready = 3'b000;

        case (owner)

            3'b001: begin
                s_wdata  = m_wdata[31:0];
                s_wstrb  = m_wstrb[3:0];
                s_wlast  = m_wlast[0];
                m_wready[0] = owner_valid && s_wready;
            end

            3'b010: begin
                s_wdata  = m_wdata[63:32];
                s_wstrb  = m_wstrb[7:4];
                s_wlast  = m_wlast[1];
                m_wready[1] = owner_valid && s_wready;
            end

            3'b100: begin
                s_wdata  = m_wdata[95:64];
                s_wstrb  = m_wstrb[11:8];
                s_wlast  = m_wlast[2];
                m_wready[2] = owner_valid && s_wready;
            end

            default: begin
                // No active write-data owner.
            end

        endcase

    end

    assign s_wvalid = owner_valid && |(owner & m_wvalid);

endmodule
