`timescale 1ns/1ps


module apb_subsystem (
    input wire clk,
    input wire resetn,

    // AXI Write Address
    input wire [31:0] s_awaddr,
    input wire [5:0]  s_awid,
    input wire [7:0]  s_awlen,
    input wire [2:0]  s_awsize,
    input wire        s_awvalid,
    input wire [1:0] s_awburst,
    output wire       s_awready,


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
    input wire        s_arvalid,
    input wire [1:0] s_arburst,
    output wire       s_arready,

    // AXI Read Data
    output wire [31:0] s_rdata,
    output wire [5:0]  s_rid,
    output wire [1:0]  s_rresp,
    output wire        s_rlast,
    output wire        s_rvalid,
    input wire         s_rready,

    // Common APB interface
    output wire [31:0] paddr,
    output wire        penable,
    output wire        pwrite,
    output wire [31:0] pwdata,
    output wire [3:0]  pstrb,

    // APB peripheral selects
    output wire psel_uart,
    output wire psel_spi,
    output wire psel_i2c,
    output wire psel_gpio,
    output wire psel_timer,
    output wire psel_pwm,

    // UART response
    input wire [31:0] uart_prdata,
    input wire        uart_pready,
    input wire        uart_pslverr,

    // SPI response
    input wire [31:0] spi_prdata,
    input wire        spi_pready,
    input wire        spi_pslverr,

    // I2C response
    input wire [31:0] i2c_prdata,
    input wire        i2c_pready,
    input wire        i2c_pslverr,

    // GPIO response
    input wire [31:0] gpio_prdata,
    input wire        gpio_pready,
    input wire        gpio_pslverr,

    // TIMER response
    input wire [31:0] timer_prdata,
    input wire        timer_pready,
    input wire        timer_pslverr,

    // PWM response
    input wire [31:0] pwm_prdata,
    input wire        pwm_pready,
    input wire        pwm_pslverr,

    // Decoder status
    output wire decode_error
);

    wire        psel;
    wire [31:0] prdata;
    wire        pready;
    wire        pslverr;

    // -------------------------------------------------
    // AXI4-to-APB bridge
    // -------------------------------------------------
    axi4_to_apb_bridge u_bridge (
        .clk       (clk),
        .resetn    (resetn),

        .s_awaddr  (s_awaddr),
        .s_awid    (s_awid),
        .s_awlen   (s_awlen),
        .s_awsize  (s_awsize),
        .s_awvalid (s_awvalid),
        .s_awready (s_awready),
        .s_awburst (s_awburst),

        .s_wdata   (s_wdata),
        .s_wstrb   (s_wstrb),
        .s_wlast   (s_wlast),
        .s_wvalid  (s_wvalid),
        .s_wready  (s_wready),

        .s_bid     (s_bid),
        .s_bresp   (s_bresp),
        .s_bvalid  (s_bvalid),
        .s_bready  (s_bready),

        .s_araddr  (s_araddr),
        .s_arid    (s_arid),
        .s_arlen   (s_arlen),
        .s_arsize  (s_arsize),
        .s_arvalid (s_arvalid),
        .s_arready (s_arready),
        .s_arburst (s_arburst),

        .s_rdata   (s_rdata),
        .s_rid     (s_rid),
        .s_rresp   (s_rresp),
        .s_rlast   (s_rlast),
        .s_rvalid  (s_rvalid),
        .s_rready  (s_rready),

        .paddr     (paddr),
        .psel      (psel),
        .penable   (penable),
        .pwrite    (pwrite),
        .pwdata    (pwdata),
        .pstrb     (pstrb),
        .prdata    (prdata),
        .pready    (pready),
        .pslverr   (pslverr)
    );

    // -------------------------------------------------
    // APB address decoder
    // -------------------------------------------------
    apb_decoder u_decoder (
        .paddr       (paddr),
        .psel        (psel),
        .psel_uart   (psel_uart),
        .psel_spi    (psel_spi),
        .psel_i2c    (psel_i2c),
        .psel_gpio   (psel_gpio),
        .psel_timer  (psel_timer),
        .psel_pwm    (psel_pwm),
        .decode_error(decode_error)
    );

    // -------------------------------------------------
    // APB response multiplexer
    // Routes the selected peripheral's response.
    // Unmapped addresses complete with an error.
    // -------------------------------------------------
    reg [31:0] mux_prdata;
    reg        mux_pready;
    reg        mux_pslverr;

    always @(*) begin
        mux_prdata = 32'b0;
        mux_pready = 1'b0;
        mux_pslverr = 1'b0;

        if (decode_error) begin
            mux_prdata = 32'b0;
            mux_pready = 1'b1;
            mux_pslverr = 1'b1;
        end
        else begin
            case (1'b1)
                psel_uart: begin
                    mux_prdata = uart_prdata;
                    mux_pready = uart_pready;
                    mux_pslverr = uart_pslverr;
                end

                psel_spi: begin
                    mux_prdata = spi_prdata;
                    mux_pready = spi_pready;
                    mux_pslverr = spi_pslverr;
                end

                psel_i2c: begin
                    mux_prdata = i2c_prdata;
                    mux_pready = i2c_pready;
                    mux_pslverr = i2c_pslverr;
                end

                psel_gpio: begin
                    mux_prdata = gpio_prdata;
                    mux_pready = gpio_pready;
                    mux_pslverr = gpio_pslverr;
                end

                psel_timer: begin
                    mux_prdata = timer_prdata;
                    mux_pready = timer_pready;
                    mux_pslverr = timer_pslverr;
                end

                psel_pwm: begin
                    mux_prdata = pwm_prdata;
                    mux_pready = pwm_pready;
                    mux_pslverr = pwm_pslverr;
                end

                default: begin
                    mux_prdata = 32'b0;
                    mux_pready = 1'b0;
                    mux_pslverr = 1'b0;
                end
            endcase
        end
    end

    assign prdata  = mux_prdata;
    assign pready  = mux_pready;
    assign pslverr = mux_pslverr;

endmodule
