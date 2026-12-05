
`timescale 1ns/1ps

module apb_pwm (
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

    output reg         pwm_out
);

    localparam ADDR_CTRL   = 32'h00;
    localparam ADDR_PERIOD = 32'h04;
    localparam ADDR_DUTY   = 32'h08;
    localparam ADDR_COUNT  = 32'h0C;
    localparam ADDR_STATUS = 32'h10;

    reg        pwm_enable;
    reg [31:0] pwm_period;
    reg [31:0] pwm_duty;
    reg [31:0] pwm_count;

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

    // APB read logic
    always @(*) begin
        PRDATA = 32'h00000000;

        if (PSEL && !PWRITE) begin
            case (PADDR[7:0])
                ADDR_CTRL:
                    PRDATA[0] = pwm_enable;

                ADDR_PERIOD:
                    PRDATA = pwm_period;

                ADDR_DUTY:
                    PRDATA = pwm_duty;

                ADDR_COUNT:
                    PRDATA = pwm_count;

                ADDR_STATUS:
                    PRDATA[0] = pwm_enable;

                default:
                    PRDATA = 32'h00000000;
            endcase
        end
    end

    // PWM counter and APB register writes
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            pwm_enable  <= 1'b0;
            pwm_period  <= 32'd0;
            pwm_duty    <= 32'd0;
            pwm_count   <= 32'd0;
            pwm_out     <= 1'b0;
            PSLVERR     <= 1'b0;
        end
        else begin
            PSLVERR <= 1'b0;

            // PWM waveform generation
            if (!pwm_enable || pwm_period == 32'd0) begin
                pwm_count <= 32'd0;
                pwm_out   <= 1'b0;
            end
            else begin
                if (pwm_count >= pwm_period - 1'b1)
                    pwm_count <= 32'd0;
                else
                    pwm_count <= pwm_count + 1'b1;

                if (pwm_duty >= pwm_period)
                    pwm_out <= 1'b1;
                else
                    pwm_out <= (pwm_count < pwm_duty);
            end

            // APB access
            if (apb_access) begin
                if (PWRITE) begin
                    case (PADDR[7:0])

                        ADDR_CTRL: begin
                            if (PSTRB[0])
                                pwm_enable <= PWDATA[0];
                        end

                        ADDR_PERIOD: begin
                            pwm_period <=
                                (pwm_period & ~write_mask) |
                                (PWDATA & write_mask);
                        end

                        ADDR_DUTY: begin
                            pwm_duty <=
                                (pwm_duty & ~write_mask) |
                                (PWDATA & write_mask);
                        end

                        // COUNT and STATUS are read-only
                        ADDR_COUNT,
                        ADDR_STATUS: begin
                            PSLVERR <= 1'b1;
                        end

                        default: begin
                            PSLVERR <= 1'b1;
                        end
                    endcase
                end
                else begin
                    case (PADDR[7:0])
                        ADDR_CTRL,
                        ADDR_PERIOD,
                        ADDR_DUTY,
                        ADDR_COUNT,
                        ADDR_STATUS: begin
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
