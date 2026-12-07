
`timescale 1ns/1ps

module apb_uart (
    input  wire        PCLK,
    input  wire        PRESETn,

    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [31:0] PADDR,
    input  wire [31:0] PWDATA,
    input  wire [3:0]  PSTRB,
    output wire [31:0] PRDATA,
    output wire        PREADY,
    output reg         PSLVERR,

    input  wire        rx,
    output reg         tx
);

    // Register offsets
    localparam CTRL     = 8'h00;
    localparam BAUD_DIV = 8'h04;
    localparam STATUS   = 8'h08;
    localparam TXDATA   = 8'h0C;
    localparam RXDATA   = 8'h10;

    // UART configuration
    reg        uart_enable;
    reg        tx_enable;
    reg        rx_enable;
    reg [15:0] baud_div;

    // Transmitter
    reg [7:0] tx_shift;
    reg [3:0] tx_bit_count;
    reg [15:0] tx_counter;
    reg [1:0] tx_state;

    localparam TX_IDLE  = 2'd0;
    localparam TX_START = 2'd1;
    localparam TX_DATA  = 2'd2;
    localparam TX_STOP  = 2'd3;

    // Receiver
    reg rx_meta;
    reg rx_sync;
    reg [7:0] rx_shift;
    reg [3:0] rx_bit_count;
    reg [15:0] rx_counter;
    reg [1:0] rx_state;
    reg [7:0] rx_data;
    reg       rx_valid;

    localparam RX_IDLE  = 2'd0;
    localparam RX_START = 2'd1;
    localparam RX_DATA  = 2'd2;
    localparam RX_STOP  = 2'd3;

    wire apb_access;
    wire tx_busy;
    wire tx_ready;

    assign apb_access = PSEL && PENABLE;
    assign tx_busy = (tx_state != TX_IDLE);
    assign tx_ready = uart_enable && tx_enable && !tx_busy;

    assign PREADY = 1'b1;

    // ------------------------------------------------
    // APB read register mux
    // ------------------------------------------------
    reg [31:0] read_data;

    always @(*) begin
        read_data = 32'b0;

        case (PADDR[7:0])
            CTRL: begin
                read_data[0] = uart_enable;
                read_data[1] = tx_enable;
                read_data[2] = rx_enable;
            end

            BAUD_DIV: begin
                read_data = {16'b0, baud_div};
            end

            STATUS: begin
                read_data[0] = tx_busy;
                read_data[1] = rx_valid;
                read_data[2] = tx_ready;
            end

            TXDATA: begin
                read_data = {24'b0, tx_shift};
            end

            RXDATA: begin
                read_data = {24'b0, rx_data};
            end

            default: begin
                read_data = 32'b0;
            end
        endcase
    end

    assign PRDATA = read_data;

    // ------------------------------------------------
    // APB PSLVERR (combinational during ACCESS phase)
    // ------------------------------------------------
    always @(*) begin
        PSLVERR = 1'b0;

        if (apb_access) begin
            if (PWRITE) begin
                case (PADDR[7:0])
                    CTRL: PSLVERR = 1'b0;

                    BAUD_DIV: begin
                        if ((PSTRB[0] || PSTRB[1]) && (PWDATA[15:0] == 16'd0))
                            PSLVERR = 1'b1;
                    end

                    TXDATA: begin
                        if (PSTRB[0] && !tx_ready)
                            PSLVERR = 1'b1;
                    end

                    STATUS, RXDATA: PSLVERR = 1'b1;
                    default:        PSLVERR = 1'b1;
                endcase
            end
            else begin
                case (PADDR[7:0])
                    CTRL, BAUD_DIV, STATUS, TXDATA, RXDATA: PSLVERR = 1'b0;
                    default:                                PSLVERR = 1'b1;
                endcase
            end
        end
    end

    // ------------------------------------------------
    // APB writes and UART control registers
    // ------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            uart_enable <= 1'b0;
            tx_enable   <= 1'b0;
            rx_enable   <= 1'b0;
            baud_div    <= 16'd16;
            rx_data     <= 8'b0;
            rx_valid    <= 1'b0;
        end
        else begin
            if (apb_access && PWRITE) begin
                case (PADDR[7:0])
                    CTRL: begin
                        if (PSTRB[0]) begin
                            uart_enable <= PWDATA[0];
                            tx_enable   <= PWDATA[1];
                            rx_enable   <= PWDATA[2];
                        end
                    end

                    BAUD_DIV: begin
                        if ((PSTRB[0] || PSTRB[1]) && (PWDATA[15:0] != 16'd0))
                            baud_div <= PWDATA[15:0];
                    end

                    default: begin
                    end
                endcase
            end
            else if (apb_access && !PWRITE &&
                     PADDR[7:0] == RXDATA) begin
                rx_valid <= 1'b0;
            end
        end
    end

    // ------------------------------------------------
    // UART transmitter: 8-N-1
    // ------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            tx           <= 1'b1;
            tx_shift     <= 8'b0;
            tx_bit_count <= 4'b0;
            tx_counter   <= 16'b0;
            tx_state     <= TX_IDLE;
        end
        else begin
            case (tx_state)
                TX_IDLE: begin
                    tx <= 1'b1;
                    tx_counter <= 16'b0;
                    tx_bit_count <= 4'b0;

                    if (apb_access && PWRITE &&
                        PADDR[7:0] == TXDATA &&
                        PSTRB[0] && tx_ready) begin
                        tx_shift <= PWDATA[7:0];
                        tx <= 1'b0;
                        tx_state <= TX_START;
                        tx_counter <= 16'b0;
                    end
                end

                TX_START: begin
                    if (tx_counter >= baud_div - 1'b1) begin
                        tx_counter <= 16'b0;
                        tx <= tx_shift[0];
                        tx_state <= TX_DATA;
                        tx_bit_count <= 4'd0;
                    end
                    else begin
                        tx_counter <= tx_counter + 1'b1;
                    end
                end

                TX_DATA: begin
                    if (tx_counter >= baud_div - 1'b1) begin
                        tx_counter <= 16'b0;

                        if (tx_bit_count == 4'd7) begin
                            tx <= 1'b1;
                            tx_state <= TX_STOP;
                        end
                        else begin
                            tx_bit_count <= tx_bit_count + 1'b1;
                            tx_shift <= {1'b0, tx_shift[7:1]};
                            tx <= tx_shift[1];
                        end
                    end
                    else begin
                        tx_counter <= tx_counter + 1'b1;
                    end
                end

                TX_STOP: begin
                    if (tx_counter >= baud_div - 1'b1) begin
                        tx_counter <= 16'b0;
                        tx <= 1'b1;
                        tx_state <= TX_IDLE;
                    end
                    else begin
                        tx_counter <= tx_counter + 1'b1;
                    end
                end

                default: begin
                    tx_state <= TX_IDLE;
                    tx <= 1'b1;
                end
            endcase
        end
    end

    // ------------------------------------------------
    // Synchronize asynchronous UART RX input
    // ------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end
        else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    // ------------------------------------------------
    // UART receiver: 8-N-1
    // ------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            rx_shift     <= 8'b0;
            rx_bit_count <= 4'b0;
            rx_counter   <= 16'b0;
            rx_state     <= RX_IDLE;
            rx_data      <= 8'b0;
            rx_valid     <= 1'b0;
        end
        else if (!uart_enable || !rx_enable) begin
            rx_state <= RX_IDLE;
            rx_counter <= 16'b0;
            rx_bit_count <= 4'b0;
        end
        else begin
            case (rx_state)
                RX_IDLE: begin
                    rx_counter <= 16'b0;
                    rx_bit_count <= 4'b0;

                    if (!rx_sync) begin
                        rx_state <= RX_START;
                        rx_counter <= 16'b0;
                    end
                end

                RX_START: begin
                    // Sample halfway through the start bit.
                    if (rx_counter >= ((baud_div >> 1) - 1'b1)) begin
                        rx_counter <= 16'b0;

                        if (!rx_sync) begin
                            rx_state <= RX_DATA;
                            rx_bit_count <= 4'd0;
                        end
                        else begin
                            rx_state <= RX_IDLE;
                        end
                    end
                    else begin
                        rx_counter <= rx_counter + 1'b1;
                    end
                end

                RX_DATA: begin
                    if (rx_counter >= baud_div - 1'b1) begin
                        rx_counter <= 16'b0;
                        rx_shift <= {rx_sync, rx_shift[7:1]};

                        if (rx_bit_count == 4'd7) begin
                            rx_bit_count <= 4'd0;
                            rx_state <= RX_STOP;
                        end
                        else begin
                            rx_bit_count <= rx_bit_count + 1'b1;
                        end
                    end
                    else begin
                        rx_counter <= rx_counter + 1'b1;
                    end
                end

                RX_STOP: begin
                    if (rx_counter >= baud_div - 1'b1) begin
                        rx_counter <= 16'b0;
                        rx_state <= RX_IDLE;

                        if (rx_sync) begin
                            rx_data <= rx_shift;
                            rx_valid <= 1'b1;
                        end
                    end
                    else begin
                        rx_counter <= rx_counter + 1'b1;
                    end
                end

                default: begin
                    rx_state <= RX_IDLE;
                end
            endcase
        end
    end

endmodule
