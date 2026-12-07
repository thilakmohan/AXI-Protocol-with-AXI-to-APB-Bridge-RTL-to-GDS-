
`timescale 1ns/1ps
module apb_i2c (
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

    inout  wire        scl,
    inout  wire        sda
);

    localparam CTRL      = 8'h00;
    localparam SLAVE_ADDR= 8'h04;
    localparam TXDATA    = 8'h08;
    localparam STATUS    = 8'h0C;
    localparam CLK_DIV   = 8'h10;

    localparam IDLE      = 3'd0;
    localparam START     = 3'd1;
    localparam SEND      = 3'd2;
    localparam ACK       = 3'd3;
    localparam STOP      = 3'd4;
    localparam COMPLETE  = 3'd5;

    reg        i2c_enable;
    reg [6:0]  slave_addr;
    reg [7:0]  tx_data;
    reg [15:0] clk_div;

    reg [2:0]  state;
    reg [3:0]  bit_count;
    reg [15:0] clk_count;
    reg [7:0]  shift_reg;
    reg        address_phase;
    reg        busy;
    reg        done;
    reg        ack_error;

    reg scl_drive_low;
    reg sda_drive_low;

    wire apb_access;
    wire tick;

    assign apb_access = PSEL && PENABLE;
    assign PREADY = 1'b1;

    // Open-drain bus: drive low or release the line.
    assign scl = scl_drive_low ? 1'b0 : 1'bz;
    assign sda = sda_drive_low ? 1'b0 : 1'bz;

    // A tick occurs once per programmed divider interval.
    assign tick = (clk_count >= clk_div - 1'b1);

    // ------------------------------------------------
    // APB READ MUX
    // ------------------------------------------------
    always @(*) begin
        PRDATA = 32'b0;

        case (PADDR[7:0])
            CTRL: begin
                PRDATA[0] = i2c_enable;
            end

            SLAVE_ADDR: begin
                PRDATA[6:0] = slave_addr;
            end

            TXDATA: begin
                PRDATA[7:0] = tx_data;
            end

            STATUS: begin
                PRDATA[0] = busy;
                PRDATA[1] = done;
                PRDATA[2] = ack_error;
            end

            CLK_DIV: begin
                PRDATA[15:0] = clk_div;
            end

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
                    CTRL: PSLVERR = 1'b0;

                    SLAVE_ADDR: begin
                        if (PSTRB[0] && (PWDATA[7:0] > 8'h7F))
                            PSLVERR = 1'b1;
                    end

                    TXDATA: begin
                        if (PSTRB[0] && (!i2c_enable || busy))
                            PSLVERR = 1'b1;
                    end

                    STATUS: PSLVERR = 1'b1;

                    CLK_DIV: begin
                        if ((PSTRB[0] || PSTRB[1]) && (PWDATA[15:0] == 16'd0))
                            PSLVERR = 1'b1;
                    end

                    default: PSLVERR = 1'b1;
                endcase
            end
            else begin
                case (PADDR[7:0])
                    CTRL, SLAVE_ADDR, TXDATA, STATUS, CLK_DIV: PSLVERR = 1'b0;
                    default:                                   PSLVERR = 1'b1;
                endcase
            end
        end
    end

    // ------------------------------------------------
    // APB REGISTERS
    // ------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            i2c_enable <= 1'b0;
            slave_addr <= 7'h42;
            tx_data    <= 8'b0;
            clk_div    <= 16'd4;
        end
        else begin
            if (apb_access && PWRITE) begin
                case (PADDR[7:0])
                    CTRL: begin
                        if (PSTRB[0])
                            i2c_enable <= PWDATA[0];
                    end

                    SLAVE_ADDR: begin
                        if (PSTRB[0] && (PWDATA[7:0] <= 8'h7F))
                            slave_addr <= PWDATA[6:0];
                    end

                    TXDATA: begin
                        if (PSTRB[0] && i2c_enable && !busy)
                            tx_data <= PWDATA[7:0];
                    end

                    CLK_DIV: begin
                        if ((PSTRB[0] || PSTRB[1]) && (PWDATA[15:0] != 16'd0))
                            clk_div <= PWDATA[15:0];
                    end

                    default: begin
                    end
                endcase
            end
        end
    end

    // ------------------------------------------------
    // I2C MASTER WRITE ENGINE
    // Sends START, address + write bit, ACK,
    // data byte, ACK, and STOP.
    // ------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            state          <= IDLE;
            scl_drive_low  <= 1'b0;
            sda_drive_low  <= 1'b0;
            clk_count      <= 16'b0;
            shift_reg      <= 8'b0;
            bit_count      <= 4'b0;
            address_phase  <= 1'b0;
            busy           <= 1'b0;
            done           <= 1'b0;
            ack_error      <= 1'b0;
        end
        else begin
            if (apb_access && !PWRITE && PADDR[7:0] == STATUS)
                done <= 1'b0;

            case (state)
                IDLE: begin
                    scl_drive_low <= 1'b0;
                    sda_drive_low <= 1'b0;
                    clk_count <= 16'b0;
                    bit_count <= 4'b0;
                    busy <= 1'b0;

                    if (i2c_enable && apb_access && PWRITE &&
                        PADDR[7:0] == TXDATA && PSTRB[0] &&
                        !busy) begin
                        // Address byte: {7-bit address, write=0}
                        shift_reg <= {slave_addr, 1'b0};
                        address_phase <= 1'b1;
                        busy <= 1'b1;
                        done <= 1'b0;
                        ack_error <= 1'b0;
                        state <= START;
                    end
                end

                START: begin
                    // START: SDA falls while SCL is released high.
                    scl_drive_low <= 1'b0;
                    sda_drive_low <= 1'b1;

                    if (tick) begin
                        clk_count <= 16'b0;
                        bit_count <= 4'd0;
                        state <= SEND;
                    end
                    else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                SEND: begin
                    if (tick) begin
                        clk_count <= 16'b0;

                        if (!scl_drive_low) begin
                            // Begin low phase, then present data.
                            scl_drive_low <= 1'b1;
                            sda_drive_low <= ~shift_reg[7];
                        end
                        else begin
                            // Release SCL for the high phase.
                            scl_drive_low <= 1'b0;

                            if (bit_count == 4'd7) begin
                                state <= ACK;
                            end
                            else begin
                                shift_reg <= {shift_reg[6:0], 1'b0};
                                bit_count <= bit_count + 1'b1;
                            end
                        end
                    end
                    else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                ACK: begin
                    if (tick) begin
                        clk_count <= 16'b0;

                        if (!scl_drive_low) begin
                            // Release SDA so the slave can ACK.
                            scl_drive_low <= 1'b1;
                            sda_drive_low <= 1'b0;
                        end
                        else begin
                            // Raise SCL and sample ACK/NACK.
                            scl_drive_low <= 1'b0;

                            if (sda)
                                ack_error <= 1'b1;

                            if (address_phase) begin
                                // Prepare the data byte.
                                shift_reg <= tx_data;
                                address_phase <= 1'b0;
                                bit_count <= 4'd0;
                                state <= SEND;
                            end
                            else begin
                                state <= STOP;
                            end
                        end
                    end
                    else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                STOP: begin
                    if (tick) begin
                        clk_count <= 16'b0;

                        if (scl_drive_low) begin
                            // Release SCL first.
                            scl_drive_low <= 1'b0;
                        end
                        else begin
                            // Release SDA while SCL is high.
                            sda_drive_low <= 1'b0;
                            state <= COMPLETE;
                        end
                    end
                    else begin
                        clk_count <= clk_count + 1'b1;
                    end
                end

                COMPLETE: begin
                    busy <= 1'b0;
                    done <= 1'b1;
                    scl_drive_low <= 1'b0;
                    sda_drive_low <= 1'b0;
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                    busy <= 1'b0;
                    scl_drive_low <= 1'b0;
                    sda_drive_low <= 1'b0;
                end
            endcase
        end
    end

endmodule
