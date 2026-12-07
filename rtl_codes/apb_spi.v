

`timescale 1ns/1ps
module apb_spi (
    input  wire        PCLK,
    input  wire        PRESETn,

    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [31:0] PADDR,
    input  wire [31:0] PWDATA,
    input  wire [3:0]  PSTRB,
    output reg  [31:0] PRDATA,
    output wire        PREADY,
    output reg         PSLVERR,

    output reg         sclk,
    output reg         mosi,
    input  wire        miso,
    output reg         cs_n
);

    localparam CTRL   = 8'h00;
    localparam CLKDIV = 8'h04;
    localparam STATUS = 8'h08;
    localparam TXDATA = 8'h0C;
    localparam RXDATA = 8'h10;
    localparam CSREG  = 8'h14;

    reg        spi_enable;
    reg        cpol;
    reg        cpha;
    reg [15:0] clk_div;

    reg [7:0] tx_shift;
    reg [7:0] rx_shift;
    reg [7:0] rx_data;

    reg [3:0]  bit_count;
    reg [15:0] clk_count;
    reg        busy;
    reg        done;
    reg        cs_enable;

    reg [1:0] state;

    localparam IDLE  = 2'd0;
    localparam LEAD  = 2'd1;
    localparam TRAIL = 2'd2;

    wire apb_access;

    assign apb_access = PSEL && PENABLE;
    assign PREADY = 1'b1;

    // ------------------------------------------------
    // APB READ MUX
    // ------------------------------------------------
    always @(*) begin
        PRDATA = 32'b0;

        case (PADDR[7:0])
            CTRL: begin
                PRDATA[0] = spi_enable;
                PRDATA[1] = cpol;
                PRDATA[2] = cpha;
            end

            CLKDIV: PRDATA = {16'b0, clk_div};

            STATUS: begin
                PRDATA[0] = busy;
                PRDATA[1] = done;
            end

            TXDATA: PRDATA = {24'b0, tx_shift};
            RXDATA: PRDATA = {24'b0, rx_data};
            CSREG:  PRDATA[0] = cs_enable;

            default: PRDATA = 32'b0;
        endcase
    end

    // ------------------------------------------------
    // APB PSLVERR (combinational during ACCESS phase)
    // ------------------------------------------------
    always @(*) begin
        PSLVERR = 1'b0;

        if (apb_access) begin
            if (PWRITE) begin
                case (PADDR[7:0])
                    CTRL, CSREG: PSLVERR = 1'b0;

                    CLKDIV: begin
                        if ((PSTRB[0] || PSTRB[1]) && (PWDATA[15:0] == 16'd0))
                            PSLVERR = 1'b1;
                    end

                    TXDATA: begin
                        if (PSTRB[0] && (!spi_enable || !cs_enable || busy))
                            PSLVERR = 1'b1;
                    end

                    STATUS, RXDATA: PSLVERR = 1'b1;
                    default:        PSLVERR = 1'b1;
                endcase
            end
            else begin
                case (PADDR[7:0])
                    CTRL, CLKDIV, STATUS, TXDATA, RXDATA, CSREG: PSLVERR = 1'b0;
                    default:                                     PSLVERR = 1'b1;
                endcase
            end
        end
    end

    // ------------------------------------------------
    // APB REGISTERS
    // ------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            spi_enable <= 1'b0;
            cpol       <= 1'b0;
            cpha       <= 1'b0;
            clk_div    <= 16'd4;
            cs_enable  <= 1'b0;
        end
        else begin
            if (apb_access && PWRITE) begin
                case (PADDR[7:0])
                    CTRL: begin
                        if (PSTRB[0]) begin
                            spi_enable <= PWDATA[0];
                            cpol       <= PWDATA[1];
                            cpha       <= PWDATA[2];
                        end
                    end

                    CLKDIV: begin
                        if ((PSTRB[0] || PSTRB[1]) && (PWDATA[15:0] != 16'd0))
                            clk_div <= PWDATA[15:0];
                    end

                    CSREG: begin
                        if (PSTRB[0])
                            cs_enable <= PWDATA[0];
                    end

                    default: begin
                    end
                endcase
            end
        end
    end

    // ------------------------------------------------
    // SPI MASTER ENGINE
    // Supports Mode 0 correctly for initial validation.
    // ------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            sclk      <= 1'b0;
            mosi      <= 1'b0;
            cs_n      <= 1'b1;
            tx_shift  <= 8'b0;
            rx_shift  <= 8'b0;
            rx_data   <= 8'b0;
            bit_count <= 4'd0;
            clk_count <= 16'd0;
            busy      <= 1'b0;
            done      <= 1'b0;
            state     <= IDLE;
        end
        else begin
            if (apb_access && !PWRITE && PADDR[7:0] == STATUS)
                done <= 1'b0;

            case (state)

                IDLE: begin
                    sclk      <= cpol;
                    cs_n      <= 1'b1;
                    clk_count <= 16'd0;
                    bit_count <= 4'd0;
                    busy      <= 1'b0;

                    if (spi_enable && cs_enable &&
                        apb_access && PWRITE &&
                        PADDR[7:0] == TXDATA &&
                        PSTRB[0] && !busy) begin

                        // Load the transfer directly from PWDATA.
                        // Do not use old tx_shift[7] here.
                        tx_shift <= PWDATA[7:0];
                        mosi     <= PWDATA[7];
                        rx_shift <= 8'b0;

                        busy      <= 1'b1;
                        done      <= 1'b0;
                        cs_n      <= 1'b0;
                        sclk      <= cpol;
                        clk_count <= 16'd0;
                        bit_count <= 4'd0;
                        state     <= LEAD;
                    end
                end

                LEAD: begin
                    if (clk_count >= clk_div - 1'b1) begin
                        clk_count <= 16'd0;

                        // Mode 0: leading edge is rising edge.
                        sclk <= ~cpol;

                        if (cpha == 1'b0)
                            rx_shift <= {rx_shift[6:0], miso};

                        state <= TRAIL;
                    end
                    else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                TRAIL: begin
                    if (clk_count >= clk_div - 1'b1) begin
                        clk_count <= 16'd0;
                        sclk <= cpol;

                        if (cpha == 1'b1)
                            rx_shift <= {rx_shift[6:0], miso};

                        if (bit_count == 4'd7) begin
                            // Final receive sample was taken at the
                            // preceding LEAD edge in Mode 0.
                            rx_data <= (cpha == 1'b0)
                                       ? rx_shift
                                       : {rx_shift[6:0], miso};

                            busy  <= 1'b0;
                            done  <= 1'b1;
                            cs_n  <= 1'b1;
                            mosi  <= 1'b0;
                            state <= IDLE;
                        end
                        else begin
                            bit_count <= bit_count + 1'b1;

                            // Shift the next transmit bit onto MOSI.
                            tx_shift <= {tx_shift[6:0], 1'b0};
                            mosi <= tx_shift[6];

                            state <= LEAD;
                        end
                    end
                    else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                default: begin
                    state <= IDLE;
                    busy  <= 1'b0;
                    cs_n  <= 1'b1;
                    sclk  <= cpol;
                end
            endcase
        end
    end

endmodule
