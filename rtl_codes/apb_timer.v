
`timescale 1ns/1ps

module apb_timer (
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

    output wire        irq
);

    // APB register offsets
    localparam ADDR_CTRL      = 32'h00;
    localparam ADDR_LOAD      = 32'h04;
    localparam ADDR_COUNT     = 32'h08;
    localparam ADDR_STATUS    = 32'h0C;
    localparam ADDR_IRQ_EN    = 32'h10;

    reg        timer_enable;
    reg        periodic_mode;
    reg [31:0] timer_load;
    reg [31:0] timer_count;
    reg        timeout_flag;
    reg        irq_enable;

    wire apb_access;
    wire [31:0] write_mask;

    assign PREADY = 1'b1;
    assign apb_access = PSEL && PENABLE;
    assign write_mask = {
        {8{PSTRB[3]}},
        {8{PSTRB[2]}},
        {8{PSTRB[1]}},
        {8{PSTRB[0]}}
    };

    assign irq = timeout_flag && irq_enable;

    // APB read logic
    always @(*) begin
        PRDATA = 32'h00000000;

        if (PSEL && !PWRITE) begin
            case (PADDR[7:0])
                ADDR_CTRL: begin
                    PRDATA[0] = timer_enable;
                    PRDATA[1] = periodic_mode;
                end

                ADDR_LOAD: begin
                    PRDATA = timer_load;
                end

                ADDR_COUNT: begin
                    PRDATA = timer_count;
                end

                ADDR_STATUS: begin
                    PRDATA[0] = timeout_flag;
                end

                ADDR_IRQ_EN: begin
                    PRDATA[0] = irq_enable;
                end

                default: begin
                    PRDATA = 32'h00000000;
                end
            endcase
        end
    end

    // Timer and APB register write logic
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            timer_enable  <= 1'b0;
            periodic_mode <= 1'b0;
            timer_load    <= 32'd0;
            timer_count   <= 32'd0;
            timeout_flag  <= 1'b0;
            irq_enable    <= 1'b0;
            PSLVERR       <= 1'b0;
        end
        else begin
            PSLVERR <= 1'b0;

            // Timer countdown
            if (timer_enable) begin
                if (timer_count > 32'd1) begin
                    timer_count <= timer_count - 1'b1;
                end
                else begin
                    // Timeout occurs when the count reaches one
                    timer_count  <= 32'd0;
                    timeout_flag <= 1'b1;

                    if (periodic_mode) begin
                        timer_count <= timer_load;
                    end
                    else begin
                        timer_enable <= 1'b0;
                    end
                end
            end

            // APB register access
            if (apb_access) begin
                if (PWRITE) begin
                    case (PADDR[7:0])

                        
                        ADDR_CTRL: begin
                            if (PSTRB[0]) begin
                                periodic_mode <= PWDATA[1];

                                if (PWDATA[0] && !timer_enable) begin
                                    timer_count <= timer_load;
                                    timer_enable <= 1'b1;
                                end
                                else begin
                                    timer_enable <= PWDATA[0];
                                end
                            end
                        end


                        ADDR_LOAD: begin
                            timer_load <=
                                (timer_load & ~write_mask) |
                                (PWDATA & write_mask);
                        end

                        // COUNT is read-only
                        ADDR_COUNT: begin
                            PSLVERR <= 1'b1;
                        end

                        // Write-one-to-clear timeout flag
                        ADDR_STATUS: begin
                            if (PSTRB[0] && PWDATA[0])
                                timeout_flag <= 1'b0;
                        end

                        ADDR_IRQ_EN: begin
                            if (PSTRB[0])
                                irq_enable <= PWDATA[0];
                        end

                        default: begin
                            PSLVERR <= 1'b1;
                        end
                    endcase
                end
                else begin
                    case (PADDR[7:0])
                        ADDR_CTRL,
                        ADDR_LOAD,
                        ADDR_COUNT,
                        ADDR_STATUS,
                        ADDR_IRQ_EN: begin
                            // Valid read
                        end

                        default: begin
                            PSLVERR <= 1'b1;
                        end
                    endcase
                end
            end
        end
    end

endmodule
