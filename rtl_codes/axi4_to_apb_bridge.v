
`timescale 1ns/1ps
module axi4_to_apb_bridge (
    input wire clk,
    input wire resetn,

    // AXI Write Address
    input wire [31:0] s_awaddr,
    input wire [5:0]  s_awid,
    input wire [7:0]  s_awlen,
    input wire [2:0]  s_awsize,
    input wire [1:0]  s_awburst,
    input wire       s_awvalid,
    output wire      s_awready,

    // AXI Write Data
    input wire [31:0] s_wdata,
    input wire [3:0]  s_wstrb,
    input wire        s_wlast,
    input wire        s_wvalid,
    output wire       s_wready,

    // AXI Write Response
    output wire [5:0] s_bid,
    output wire [1:0] s_bresp,
    output wire       s_bvalid,
    input wire        s_bready,

    // AXI Read Address
    input wire [31:0] s_araddr,
    input wire [5:0]  s_arid,
    input wire [7:0]  s_arlen,
    input wire [2:0]  s_arsize,
    input wire [1:0]  s_arburst,
    input wire        s_arvalid,
    output wire       s_arready,

    // AXI Read Data
    output wire [5:0]  s_rid,
    output wire [31:0] s_rdata,
    output wire [1:0]  s_rresp,
    output wire        s_rlast,
    output wire        s_rvalid,
    input wire         s_rready,

    // APB4 interface
    output reg [31:0] paddr,
    output reg        psel,
    output reg        penable,
    output reg        pwrite,
    output reg [31:0] pwdata,
    output reg [3:0]  pstrb,

    input wire [31:0] prdata,
    input wire        pready,
    input wire        pslverr
);

    // AXI response encodings
    localparam [1:0] RESP_OKAY   = 2'b00;
    localparam [1:0] RESP_SLVERR = 2'b10;

    // FSM states
    localparam [2:0] IDLE      = 3'd0;
    localparam [2:0] W_SETUP   = 3'd1;
    localparam [2:0] W_ACCESS  = 3'd2;
    localparam [2:0] W_NEXT    = 3'd3;
    localparam [2:0] W_RESP    = 3'd4;
    localparam [2:0] R_SETUP   = 3'd5;
    localparam [2:0] R_ACCESS  = 3'd6;
    localparam [2:0] R_RESP    = 3'd7;

    reg [2:0] state;

    // Write transaction holding registers
    reg aw_pending;
    reg w_pending;
    reg w_err_drain;

    reg [31:0] awaddr_reg;
    reg [5:0]  awid_reg;
    reg [7:0]  awlen_reg;
    reg [2:0]  awsize_reg;
    reg [1:0]  awburst_reg;
    reg [7:0]  w_beat_count;

    reg [31:0] wdata_reg;
    reg [3:0]  wstrb_reg;
    reg        wlast_reg;

    // Read transaction holding registers
    reg [31:0] araddr_reg;
    reg [5:0]  arid_reg;
    reg [7:0]  arlen_reg;
    reg [2:0]  arsize_reg;
    reg [1:0]  arburst_reg;
    reg [7:0]  r_beat_count;
    reg        r_err_burst;

    // Response holding registers
    reg [1:0] bresp_reg;
    reg [1:0] rresp_reg;
    reg [31:0] rdata_reg;

    function [31:0] next_burst_addr;
        input [31:0] cur_addr;
        input [1:0]  burst_type;
        input [7:0]  burst_len;
        reg   [31:0] wrap_mask;
        begin
            case (burst_type)
                2'b00: next_burst_addr = cur_addr; // FIXED
                2'b01: next_burst_addr = cur_addr + 32'd4; // INCR
                2'b10: begin // WRAP
                    wrap_mask = {26'b0, burst_len[3:0], 2'b11};
                    next_burst_addr = (cur_addr & ~wrap_mask) | ((cur_addr + 32'd4) & wrap_mask);
                end
                default: next_burst_addr = cur_addr;
            endcase
        end
    endfunction

    function is_valid_burst;
        input [1:0] burst_type;
        input [7:0] burst_len;
        begin
            if (burst_type == 2'b11)
                is_valid_burst = 1'b0;
            else if (burst_type == 2'b10)
                is_valid_burst = (burst_len == 8'd1) || (burst_len == 8'd3) ||
                                 (burst_len == 8'd7) || (burst_len == 8'd15);
            else
                is_valid_burst = 1'b1;
        end
    endfunction

    // -----------------------------------------------------
    // AXI READY/VALID signals
    // -----------------------------------------------------

    // One transaction at a time.
    // AW and W may arrive independently.
    assign s_awready =
        (state == IDLE) && !aw_pending;

    assign s_wready =
        ((state == IDLE) && !w_pending) || (state == W_NEXT);

    // Give a pending or newly presented write priority
    // over accepting a read address.
    assign s_arready =
        (state == IDLE) &&
        !aw_pending &&
        !w_pending &&
        !s_awvalid &&
        !s_wvalid;

    assign s_bid = awid_reg;
    assign s_bresp = bresp_reg;
    assign s_bvalid = (state == W_RESP);

    assign s_rid = arid_reg;
    assign s_rdata = rdata_reg;
    assign s_rresp = rresp_reg;
    assign s_rlast = (state == R_RESP) && (r_beat_count == arlen_reg);
    assign s_rvalid = (state == R_RESP);

    // -----------------------------------------------------
    // APB output decoding
    // -----------------------------------------------------

    always @(*) begin
        paddr   = 32'b0;
        psel    = 1'b0;
        penable = 1'b0;
        pwrite  = 1'b0;
        pwdata  = 32'b0;
        pstrb   = 4'b0;

        case (state)

            W_SETUP: begin
                paddr   = awaddr_reg;
                psel    = 1'b1;
                penable = 1'b0;
                pwrite  = 1'b1;
                pwdata  = wdata_reg;
                pstrb   = wstrb_reg;
            end

            W_ACCESS: begin
                paddr   = awaddr_reg;
                psel    = 1'b1;
                penable = 1'b1;
                pwrite  = 1'b1;
                pwdata  = wdata_reg;
                pstrb   = wstrb_reg;
            end

            R_SETUP: begin
                paddr   = araddr_reg;
                psel    = 1'b1;
                penable = 1'b0;
                pwrite  = 1'b0;
            end

            R_ACCESS: begin
                paddr   = araddr_reg;
                psel    = 1'b1;
                penable = 1'b1;
                pwrite  = 1'b0;
            end

            default: begin
                paddr   = 32'b0;
                psel    = 1'b0;
                penable = 1'b0;
                pwrite  = 1'b0;
                pwdata  = 32'b0;
                pstrb   = 4'b0;
            end

        endcase
    end

    // -----------------------------------------------------
    // AXI-to-APB bridge controller
    // -----------------------------------------------------

    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            state        <= IDLE;

            aw_pending   <= 1'b0;
            w_pending    <= 1'b0;
            w_err_drain  <= 1'b0;

            awaddr_reg   <= 32'b0;
            awid_reg     <= 6'b0;
            awlen_reg    <= 8'b0;
            awsize_reg   <= 3'b0;
            awburst_reg  <= 2'b0;
            w_beat_count <= 8'b0;

            wdata_reg    <= 32'b0;
            wstrb_reg    <= 4'b0;
            wlast_reg    <= 1'b0;

            araddr_reg   <= 32'b0;
            arid_reg     <= 6'b0;
            arlen_reg    <= 8'b0;
            arsize_reg   <= 3'b0;
            arburst_reg  <= 2'b0;
            r_beat_count <= 8'b0;
            r_err_burst  <= 1'b0;

            bresp_reg    <= RESP_OKAY;
            rresp_reg    <= RESP_OKAY;
            rdata_reg    <= 32'b0;
        end
        else begin

            case (state)

                // -----------------------------------------
                // IDLE: collect independent AW and W handshakes
                // -----------------------------------------
                IDLE: begin

                    if (s_awvalid && s_awready) begin
                        awaddr_reg  <= s_awaddr;
                        awid_reg    <= s_awid;
                        awlen_reg   <= s_awlen;
                        awsize_reg  <= s_awsize;
                        awburst_reg <= s_awburst;
                        aw_pending  <= 1'b1;
                    end

                    if (s_wvalid && s_wready) begin
                        wdata_reg  <= s_wdata;
                        wstrb_reg  <= s_wstrb;
                        wlast_reg  <= s_wlast;
                        w_pending  <= 1'b1;
                    end

                    // Process a write only after both AW and W
                    // have been captured.
                    if (aw_pending && w_pending) begin
                        aw_pending   <= 1'b0;
                        w_pending    <= 1'b0;
                        w_beat_count <= 8'd0;

                        // Supports aligned, 32-bit FIXED (2'b00), INCR (2'b01), and WRAP (2'b10) bursts.
                        if ((awsize_reg != 3'b010) ||
                            (awaddr_reg[1:0] != 2'b00) ||
                            !is_valid_burst(awburst_reg, awlen_reg) ||
                            ((awlen_reg == 8'd0) && !wlast_reg) ||
                            ((awlen_reg != 8'd0) && wlast_reg)) begin

                            bresp_reg <= RESP_SLVERR;
                            if (wlast_reg) begin
                                w_err_drain <= 1'b0;
                                state       <= W_RESP;
                            end
                            else begin
                                w_err_drain <= 1'b1;
                                state       <= W_NEXT;
                            end
                        end
                        else begin
                            bresp_reg   <= RESP_OKAY;
                            w_err_drain <= 1'b0;
                            state       <= W_SETUP;
                        end
                    end
                    else if (s_arvalid && s_arready) begin
                        araddr_reg   <= s_araddr;
                        arid_reg     <= s_arid;
                        arlen_reg    <= s_arlen;
                        arsize_reg   <= s_arsize;
                        arburst_reg  <= s_arburst;
                        r_beat_count <= 8'd0;

                        if ((s_arsize != 3'b010) ||
                            (s_araddr[1:0] != 2'b00) ||
                            !is_valid_burst(s_arburst, s_arlen)) begin

                            rdata_reg   <= 32'b0;
                            rresp_reg   <= RESP_SLVERR;
                            r_err_burst <= 1'b1;
                            state       <= R_RESP;
                        end
                        else begin
                            r_err_burst <= 1'b0;
                            state       <= R_SETUP;
                        end
                    end
                end

                // -----------------------------------------
                // APB write setup phase
                // -----------------------------------------
                W_SETUP: begin
                    state <= W_ACCESS;
                end

                // -----------------------------------------
                // APB write access phase
                // Hold signals until PREADY.
                // -----------------------------------------
                W_ACCESS: begin
                    if (pready) begin
                        if (pslverr)
                            bresp_reg <= RESP_SLVERR;

                        if (w_beat_count == awlen_reg) begin
                            state <= W_RESP;
                        end
                        else begin
                            w_beat_count <= w_beat_count + 8'd1;
                            awaddr_reg   <= next_burst_addr(awaddr_reg, awburst_reg, awlen_reg);
                            state <= W_NEXT;
                        end
                    end
                end

                // -----------------------------------------
                // Wait for next W beat in a multi-beat write
                // -----------------------------------------
                W_NEXT: begin
                    if (s_wvalid && s_wready) begin
                        wdata_reg <= s_wdata;
                        wstrb_reg <= s_wstrb;
                        wlast_reg <= s_wlast;

                        if (w_err_drain) begin
                            if (s_wlast) begin
                                w_err_drain <= 1'b0;
                                state       <= W_RESP;
                            end
                        end
                        else begin
                            if (((w_beat_count == awlen_reg) && !s_wlast) ||
                                ((w_beat_count != awlen_reg) && s_wlast))
                                bresp_reg <= RESP_SLVERR;

                            state <= W_SETUP;
                        end
                    end
                end

                // -----------------------------------------
                // AXI write response
                // -----------------------------------------
                W_RESP: begin
                    if (s_bready)
                        state <= IDLE;
                end

                // -----------------------------------------
                // APB read setup phase
                // -----------------------------------------
                R_SETUP: begin
                    state <= R_ACCESS;
                end

                // -----------------------------------------
                // APB read access phase
                // -----------------------------------------
                R_ACCESS: begin
                    if (pready) begin
                        rdata_reg <= prdata;

                        if (pslverr)
                            rresp_reg <= RESP_SLVERR;
                        else
                            rresp_reg <= RESP_OKAY;

                        state <= R_RESP;
                    end
                end

                // -----------------------------------------
                // AXI read response
                // -----------------------------------------
                R_RESP: begin
                    if (s_rready) begin
                        if (r_beat_count == arlen_reg) begin
                            r_err_burst <= 1'b0;
                            state       <= IDLE;
                        end
                        else begin
                            r_beat_count <= r_beat_count + 8'd1;
                            if (r_err_burst) begin
                                state <= R_RESP;
                            end
                            else begin
                                araddr_reg <= next_burst_addr(araddr_reg, arburst_reg, arlen_reg);
                                state <= R_SETUP;
                            end
                        end
                    end
                end

                default: begin
                    state       <= IDLE;
                    aw_pending  <= 1'b0;
                    w_pending   <= 1'b0;
                    w_err_drain <= 1'b0;
                    r_err_burst <= 1'b0;
                end

            endcase
        end
    end

endmodule
