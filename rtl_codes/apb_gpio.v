
`timescale 1ns/1ps

module apb_gpio (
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

    input  wire [31:0] gpio_i,
    output reg  [31:0] gpio_o,
    output reg  [31:0] gpio_oe,
    output wire        irq
);

    localparam GPIO_DIR       = 8'h00;
    localparam GPIO_OUT       = 8'h04;
    localparam GPIO_IN        = 8'h08;
    localparam GPIO_IRQ_EN    = 8'h0C;
    localparam GPIO_IRQ_STATUS= 8'h10;

    reg [31:0] gpio_dir;
    reg [31:0] gpio_irq_en;
    reg [31:0] gpio_irq_status;

    // Two-stage synchronizer for asynchronous GPIO inputs.
    reg [31:0] gpio_meta;
    reg [31:0] gpio_sync;
    reg [31:0] gpio_prev;

    wire apb_access;
    wire [31:0] write_mask;
    wire [31:0] changed_inputs;

    assign apb_access = PSEL && PENABLE;
    assign PREADY = 1'b1;

    assign write_mask = {
        {8{PSTRB[3]}},
        {8{PSTRB[2]}},
        {8{PSTRB[1]}},
        {8{PSTRB[0]}}
    };

    assign changed_inputs = gpio_sync ^ gpio_prev;

    // Interrupt when any enabled input-change flag is set.
    assign irq = |(gpio_irq_status & gpio_irq_en);

    // ------------------------------------------------
    // APB READ MUX
    // ------------------------------------------------
    always @(*) begin
        PRDATA = 32'b0;

        case (PADDR[7:0])
            GPIO_DIR:
                PRDATA = gpio_dir;

            GPIO_OUT:
                PRDATA = gpio_o;

            GPIO_IN:
                PRDATA = gpio_sync;

            GPIO_IRQ_EN:
                PRDATA = gpio_irq_en;

            GPIO_IRQ_STATUS:
                PRDATA = gpio_irq_status;

            default:
                PRDATA = 32'b0;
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
                    GPIO_DIR,
                    GPIO_OUT,
                    GPIO_IRQ_EN,
                    GPIO_IRQ_STATUS: PSLVERR = 1'b0;
                    default:         PSLVERR = 1'b1;
                endcase
            end
            else begin
                case (PADDR[7:0])
                    GPIO_DIR,
                    GPIO_OUT,
                    GPIO_IN,
                    GPIO_IRQ_EN,
                    GPIO_IRQ_STATUS: PSLVERR = 1'b0;
                    default:         PSLVERR = 1'b1;
                endcase
            end
        end
    end

    // ------------------------------------------------
    // GPIO REGISTERS AND INPUT SYNCHRONIZER
    // ------------------------------------------------
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            gpio_dir        <= 32'b0;
            gpio_o          <= 32'b0;
            gpio_oe         <= 32'b0;
            gpio_irq_en     <= 32'b0;
            gpio_irq_status <= 32'b0;

            gpio_meta       <= 32'b0;
            gpio_sync       <= 32'b0;
            gpio_prev       <= 32'b0;
        end
        else begin
            // Synchronize external pin inputs.
            gpio_meta <= gpio_i;
            gpio_sync <= gpio_meta;
            gpio_prev <= gpio_sync;

            // Detect changes on enabled input pins.
            gpio_irq_status <= gpio_irq_status |
                               (changed_inputs & gpio_irq_en);

            if (apb_access && PWRITE) begin
                case (PADDR[7:0])
                    GPIO_DIR: begin
                        gpio_dir <=
                            (gpio_dir & ~write_mask) |
                            (PWDATA & write_mask);
                    end

                    GPIO_OUT: begin
                        gpio_o <=
                            (gpio_o & ~write_mask) |
                            (PWDATA & write_mask);
                    end

                    GPIO_IRQ_EN: begin
                        gpio_irq_en <=
                            (gpio_irq_en & ~write_mask) |
                            (PWDATA & write_mask);
                    end

                    GPIO_IRQ_STATUS: begin
                        // Write-one-to-clear (W1C).
                        gpio_irq_status <=
                            gpio_irq_status &
                            ~(PWDATA & write_mask);
                    end

                    default: begin
                    end
                endcase
            end

            // Reflect the direction register at the output enable pins.
            gpio_oe <= gpio_dir;
        end
    end

endmodule
