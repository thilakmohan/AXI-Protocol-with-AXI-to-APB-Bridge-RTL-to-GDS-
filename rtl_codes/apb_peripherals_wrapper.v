
`timescale 1ns/1ps

module apb_peripherals_wrapper (
    input  wire        clk,
    input  wire        resetn,

    // =====================================================
    // AXI4 WRITE ADDRESS CHANNEL
    // =====================================================
    input  wire [31:0] s_awaddr,
    input  wire [5:0]  s_awid,
    input  wire [7:0]  s_awlen,
    input  wire [2:0]  s_awsize,
    input  wire [1:0]  s_awburst,
    input  wire        s_awvalid,
    output wire        s_awready,

    // =====================================================
    // AXI4 WRITE DATA CHANNEL
    // =====================================================
    input  wire [31:0] s_wdata,
    input  wire [3:0]  s_wstrb,
    input  wire        s_wlast,
    input  wire        s_wvalid,
    output wire        s_wready,

    // =====================================================
    // AXI4 WRITE RESPONSE CHANNEL
    // =====================================================
    output wire [5:0]  s_bid,
    output wire [1:0]  s_bresp,
    output wire        s_bvalid,
    input  wire        s_bready,

    // =====================================================
    // AXI4 READ ADDRESS CHANNEL
    // =====================================================
    input  wire [31:0] s_araddr,
    input  wire [5:0]  s_arid,
    input  wire [7:0]  s_arlen,
    input  wire [2:0]  s_arsize,
    input  wire [1:0]  s_arburst,
    input  wire        s_arvalid,
    output wire        s_arready,

    // =====================================================
    // AXI4 READ DATA CHANNEL
    // =====================================================
    output wire [31:0] s_rdata,
    output wire [5:0]  s_rid,
    output wire [1:0]  s_rresp,
    output wire        s_rlast,
    output wire        s_rvalid,
    input  wire        s_rready,

    // =====================================================
    // UART EXTERNAL INTERFACE
    // =====================================================
    input  wire        uart_rx,
    output wire        uart_tx,

    // =====================================================
    // SPI EXTERNAL INTERFACE
    // =====================================================
    output wire        spi_sclk,
    output wire        spi_mosi,
    input  wire        spi_miso,
    output wire        spi_cs_n,

    // =====================================================
    // I2C EXTERNAL INTERFACE
    // Open-drain SCL/SDA lines
    // =====================================================
    inout  wire        i2c_scl,
    inout  wire        i2c_sda,

    // =====================================================
    // GPIO EXTERNAL INTERFACE
    // =====================================================
    input  wire [31:0] gpio_i,
    output wire [31:0] gpio_o,
    output wire [31:0] gpio_oe,

    // =====================================================
    // INTERRUPTS & PWM OUTPUT
    // =====================================================
    output wire        gpio_irq,
    output wire        timer_irq,
    output wire        pwm_out,

    // =====================================================
    // STATUS
    // =====================================================
    output wire        decode_error
);

    // =====================================================
    // COMMON APB SIGNALS
    // =====================================================
    wire [31:0] paddr;
    wire        penable;
    wire        pwrite;
    wire [31:0] pwdata;
    wire [3:0]  pstrb;

    // Individual peripheral selects
    wire psel_uart;
    wire psel_spi;
    wire psel_i2c;
    wire psel_gpio;
    wire psel_timer;
    wire psel_pwm;

    // Individual peripheral responses
    wire [31:0] uart_prdata;
    wire        uart_pready;
    wire        uart_pslverr;

    wire [31:0] spi_prdata;
    wire        spi_pready;
    wire        spi_pslverr;

    wire [31:0] i2c_prdata;
    wire        i2c_pready;
    wire        i2c_pslverr;

    wire [31:0] gpio_prdata;
    wire        gpio_pready;
    wire        gpio_pslverr;

    wire [31:0] timer_prdata;
    wire        timer_pready;
    wire        timer_pslverr;

    wire [31:0] pwm_prdata;
    wire        pwm_pready;
    wire        pwm_pslverr;

    // =====================================================
    // 1. AXI4-TO-APB SUBSYSTEM
    // Includes:
    //   - AXI4-to-APB bridge
    //   - APB address decoder
    //   - APB response multiplexer
    // =====================================================
    apb_subsystem u_apb_subsystem (
        .clk          (clk),
        .resetn       (resetn),

        // AXI write address
        .s_awaddr     (s_awaddr),
        .s_awid       (s_awid),
        .s_awlen      (s_awlen),
        .s_awsize     (s_awsize),
        .s_awburst    (s_awburst),
        .s_awvalid    (s_awvalid),
        .s_awready    (s_awready),

        // AXI write data
        .s_wdata      (s_wdata),
        .s_wstrb      (s_wstrb),
        .s_wlast      (s_wlast),
        .s_wvalid     (s_wvalid),
        .s_wready     (s_wready),

        // AXI write response
        .s_bid        (s_bid),
        .s_bresp      (s_bresp),
        .s_bvalid     (s_bvalid),
        .s_bready     (s_bready),

        // AXI read address
        .s_araddr     (s_araddr),
        .s_arid       (s_arid),
        .s_arlen      (s_arlen),
        .s_arsize     (s_arsize),
        .s_arburst    (s_arburst),
        .s_arvalid    (s_arvalid),
        .s_arready    (s_arready),

        // AXI read data
        .s_rdata      (s_rdata),
        .s_rid        (s_rid),
        .s_rresp      (s_rresp),
        .s_rlast      (s_rlast),
        .s_rvalid     (s_rvalid),
        .s_rready     (s_rready),

        // Common APB interface
        .paddr        (paddr),
        .penable      (penable),
        .pwrite       (pwrite),
        .pwdata       (pwdata),
        .pstrb        (pstrb),

        // APB peripheral selects
        .psel_uart    (psel_uart),
        .psel_spi     (psel_spi),
        .psel_i2c     (psel_i2c),
        .psel_gpio    (psel_gpio),
        .psel_timer   (psel_timer),
        .psel_pwm     (psel_pwm),

        // UART response
        .uart_prdata  (uart_prdata),
        .uart_pready  (uart_pready),
        .uart_pslverr (uart_pslverr),

        // SPI response
        .spi_prdata   (spi_prdata),
        .spi_pready   (spi_pready),
        .spi_pslverr  (spi_pslverr),

        // I2C response
        .i2c_prdata   (i2c_prdata),
        .i2c_pready   (i2c_pready),
        .i2c_pslverr  (i2c_pslverr),

        // GPIO response
        .gpio_prdata  (gpio_prdata),
        .gpio_pready  (gpio_pready),
        .gpio_pslverr (gpio_pslverr),

        // TIMER response
        .timer_prdata (timer_prdata),
        .timer_pready (timer_pready),
        .timer_pslverr(timer_pslverr),

        // PWM response
        .pwm_prdata   (pwm_prdata),
        .pwm_pready   (pwm_pready),
        .pwm_pslverr  (pwm_pslverr),

        .decode_error (decode_error)
    );

    // =====================================================
    // 2. UART PERIPHERAL
    // Address region: 0x00000000 - 0x0000FFFF
    // =====================================================
    apb_uart u_uart (
        .PCLK     (clk),
        .PRESETn  (resetn),

        .PSEL     (psel_uart),
        .PENABLE  (penable),
        .PWRITE   (pwrite),
        .PADDR    (paddr),
        .PWDATA   (pwdata),
        .PSTRB    (pstrb),

        .PRDATA   (uart_prdata),
        .PREADY   (uart_pready),
        .PSLVERR  (uart_pslverr),

        .rx       (uart_rx),
        .tx       (uart_tx)
    );

    // =====================================================
    // 3. SPI PERIPHERAL
    // Address region: 0x00010000 - 0x0001FFFF
    // =====================================================
    apb_spi u_spi (
        .PCLK     (clk),
        .PRESETn  (resetn),

        .PSEL     (psel_spi),
        .PENABLE  (penable),
        .PWRITE   (pwrite),
        .PADDR    (paddr),
        .PWDATA   (pwdata),
        .PSTRB    (pstrb),

        .PRDATA   (spi_prdata),
        .PREADY   (spi_pready),
        .PSLVERR  (spi_pslverr),

        .sclk     (spi_sclk),
        .mosi     (spi_mosi),
        .miso     (spi_miso),
        .cs_n     (spi_cs_n)
    );

    // =====================================================
    // 4. I2C PERIPHERAL
    // Address region: 0x00020000 - 0x0002FFFF
    // =====================================================
    apb_i2c u_i2c (
        .PCLK     (clk),
        .PRESETn  (resetn),

        .PSEL     (psel_i2c),
        .PENABLE  (penable),
        .PWRITE   (pwrite),
        .PADDR    (paddr),
        .PWDATA   (pwdata),
        .PSTRB    (pstrb),

        .PRDATA   (i2c_prdata),
        .PREADY   (i2c_pready),
        .PSLVERR  (i2c_pslverr),

        .scl      (i2c_scl),
        .sda      (i2c_sda)
    );

    // =====================================================
    // 5. GPIO PERIPHERAL
    // Address region: 0x00030000 - 0x0003FFFF
    // =====================================================
    apb_gpio u_gpio (
        .PCLK     (clk),
        .PRESETn  (resetn),

        .PSEL     (psel_gpio),
        .PENABLE  (penable),
        .PWRITE   (pwrite),
        .PADDR    (paddr),
        .PWDATA   (pwdata),
        .PSTRB    (pstrb),

        .PRDATA   (gpio_prdata),
        .PREADY   (gpio_pready),
        .PSLVERR  (gpio_pslverr),

        .gpio_i   (gpio_i),
        .gpio_o   (gpio_o),
        .gpio_oe  (gpio_oe),
        .irq      (gpio_irq)
    );

    // =====================================================
    // 6. TIMER PERIPHERAL
    // Address region: 0x00040000 - 0x0004FFFF
    // =====================================================
    apb_timer u_timer (
        .PCLK     (clk),
        .PRESETn  (resetn),

        .PSEL     (psel_timer),
        .PENABLE  (penable),
        .PWRITE   (pwrite),
        .PADDR    (paddr),
        .PWDATA   (pwdata),
        .PSTRB    (pstrb),

        .PRDATA   (timer_prdata),
        .PREADY   (timer_pready),
        .PSLVERR  (timer_pslverr),

        .irq      (timer_irq)
    );

    // =====================================================
    // 7. PWM PERIPHERAL
    // Address region: 0x00050000 - 0x0005FFFF
    // =====================================================
    apb_pwm u_pwm (
        .PCLK     (clk),
        .PRESETn  (resetn),

        .PSEL     (psel_pwm),
        .PENABLE  (penable),
        .PWRITE   (pwrite),
        .PADDR    (paddr),
        .PWDATA   (pwdata),
        .PSTRB    (pstrb),

        .PRDATA   (pwm_prdata),
        .PREADY   (pwm_pready),
        .PSLVERR  (pwm_pslverr),

        .pwm_out  (pwm_out)
    );

endmodule
