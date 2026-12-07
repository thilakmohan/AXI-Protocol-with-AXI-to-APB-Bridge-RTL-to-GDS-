
`timescale 1ns/1ps

module tb_axi4_system_top;

    //=====================================================
    // CLOCK AND RESET
    //=====================================================
    reg clk;
    reg resetn;

    initial clk = 0;
    always #5 clk = ~clk;

    //=====================================================
    // MASTER 0 AXI SIGNALS
    //=====================================================
    reg [31:0] m0_awaddr, m0_wdata, m0_araddr;
    reg [3:0]  m0_awid, m0_wstrb, m0_arid;
    reg [7:0]  m0_awlen, m0_arlen;
    reg [2:0]  m0_awsize, m0_arsize;
    reg [1:0]  m0_awburst, m0_arburst;

    reg m0_awvalid, m0_wlast, m0_wvalid, m0_bready;
    reg m0_arvalid, m0_rready;

    wire m0_awready, m0_wready, m0_bvalid;
    wire [3:0] m0_bid;
    wire [1:0] m0_bresp;

    wire m0_arready, m0_rvalid, m0_rlast;
    wire [31:0] m0_rdata;
    wire [3:0] m0_rid;
    wire [1:0] m0_rresp;

    //=====================================================
    // MASTER 1 AXI SIGNALS
    //=====================================================
    reg [31:0] m1_awaddr, m1_wdata, m1_araddr;
    reg [3:0]  m1_awid, m1_wstrb, m1_arid;
    reg [7:0]  m1_awlen, m1_arlen;
    reg [2:0]  m1_awsize, m1_arsize;
    reg [1:0]  m1_awburst, m1_arburst;

    reg m1_awvalid, m1_wlast, m1_wvalid, m1_bready;
    reg m1_arvalid, m1_rready;

    wire m1_awready, m1_wready, m1_bvalid;
    wire [3:0] m1_bid;
    wire [1:0] m1_bresp;

    wire m1_arready, m1_rvalid, m1_rlast;
    wire [31:0] m1_rdata;
    wire [3:0] m1_rid;
    wire [1:0] m1_rresp;

    //=====================================================
    // MASTER 2 AXI SIGNALS
    //=====================================================
    reg [31:0] m2_awaddr, m2_wdata, m2_araddr;
    reg [3:0]  m2_awid, m2_wstrb, m2_arid;
    reg [7:0]  m2_awlen, m2_arlen;
    reg [2:0]  m2_awsize, m2_arsize;
    reg [1:0]  m2_awburst, m2_arburst;

    reg m2_awvalid, m2_wlast, m2_wvalid, m2_bready;
    reg m2_arvalid, m2_rready;

    wire m2_awready, m2_wready, m2_bvalid;
    wire [3:0] m2_bid;
    wire [1:0] m2_bresp;

    wire m2_arready, m2_rvalid, m2_rlast;
    wire [31:0] m2_rdata;
    wire [3:0] m2_rid;
    wire [1:0] m2_rresp;

    //=====================================================
    // PERIPHERAL SIGNALS
    //=====================================================
    reg uart_rx;
    wire uart_tx;

    wire spi_sclk;
    wire spi_mosi;
    wire spi_cs_n;
    reg spi_miso;

    tri1 i2c_scl;
    tri1 i2c_sda;

    reg [31:0] gpio_i;
    wire [31:0] gpio_o;
    wire [31:0] gpio_oe;

    wire gpio_irq;
    wire timer_irq;
    wire pwm_out;
    wire decode_error;

    //=====================================================
    // DUT
    //=====================================================
    axi4_system_top dut (.*);

    //=====================================================
    // TEST VARIABLES
    //=====================================================
    integer passed;
    integer failed;
    integer test_number;

    reg [31:0] read_data;
    reg [3:0] transaction_id;

    //=====================================================
    // INITIALIZE ALL INPUTS
    //=====================================================
    task initialize_signals;
    begin

        // MASTER 0
        m0_awaddr  = 0;
        m0_wdata   = 0;
        m0_araddr  = 0;
        m0_awid    = 0;
        m0_wstrb   = 4'hF;
        m0_arid    = 0;
        m0_awlen   = 0;
        m0_arlen   = 0;
        m0_awsize  = 2;
        m0_arsize  = 2;
        m0_awburst = 1;
        m0_arburst = 1;
        m0_awvalid = 0;
        m0_wlast   = 1;
        m0_wvalid  = 0;
        m0_bready  = 1;
        m0_arvalid = 0;
        m0_rready  = 1;

        // MASTER 1 - IDLE
        m1_awaddr  = 0;
        m1_wdata   = 0;
        m1_araddr  = 0;
        m1_awid    = 0;
        m1_wstrb   = 4'hF;
        m1_arid    = 0;
        m1_awlen   = 0;
        m1_arlen   = 0;
        m1_awsize  = 2;
        m1_arsize  = 2;
        m1_awburst = 1;
        m1_arburst = 1;
        m1_awvalid = 0;
        m1_wlast   = 1;
        m1_wvalid  = 0;
        m1_bready  = 1;
        m1_arvalid = 0;
        m1_rready  = 1;

        // MASTER 2 - IDLE
        m2_awaddr  = 0;
        m2_wdata   = 0;
        m2_araddr  = 0;
        m2_awid    = 0;
        m2_wstrb   = 4'hF;
        m2_arid    = 0;
        m2_awlen   = 0;
        m2_arlen   = 0;
        m2_awsize  = 2;
        m2_arsize  = 2;
        m2_awburst = 1;
        m2_arburst = 1;
        m2_awvalid = 0;
        m2_wlast   = 1;
        m2_wvalid  = 0;
        m2_bready  = 1;
        m2_arvalid = 0;
        m2_rready  = 1;

        // PERIPHERAL INPUTS
        uart_rx = 1'b1;
        spi_miso = 1'b0;
        gpio_i = 32'h00000000;

    end
    endtask

    //=====================================================
    // AXI MASTER 0 WRITE TASK
    //=====================================================
    task axi_write;

        input [31:0] address;
        input [31:0] data;
        input [3:0] id;
        input [3:0] strobe;
        output [1:0] resp;

        integer timeout;
        reg aw_done;
        reg w_done;
        reg b_done;

        begin

            aw_done = 0;
            w_done  = 0;
            b_done  = 0;
            resp    = 2'bxx;

            // Drive write address and write data
            @(negedge clk);

            m0_awaddr  = address;
            m0_awid    = id;
            m0_awlen   = 0;
            m0_awsize  = 2;
            m0_awburst = 1;
            m0_awvalid = 1;

            m0_wdata  = data;
            m0_wstrb  = strobe;
            m0_wlast  = 1;
            m0_wvalid = 1;

            timeout = 0;

            // Wait for both AW and W handshakes
            while ((!aw_done || !w_done) && timeout < 100) begin

                @(posedge clk);

                if (m0_awvalid && m0_awready)
                    aw_done = 1;

                if (m0_wvalid && m0_wready)
                    w_done = 1;

                timeout = timeout + 1;

            end

            // Deassert write request signals
            @(negedge clk);

            m0_awvalid = 0;
            m0_wvalid  = 0;

            // Wait for B response
            timeout = 0;

            while (!b_done && timeout < 100) begin

                @(posedge clk);

                if (m0_bvalid && m0_bready) begin

                    resp = m0_bresp;

                    // Verify write response ID
                    if (m0_bid !== id) begin
                        $display(
                            "ERROR: WRITE ID MISMATCH. Expected=%h Received=%h",
                            id, m0_bid
                        );
                        resp = 2'bxx;
                    end

                    b_done = 1;

                end

                timeout = timeout + 1;

            end

            if (!aw_done)
                $display("ERROR: WRITE ADDRESS HANDSHAKE TIMEOUT");

            if (!w_done)
                $display("ERROR: WRITE DATA HANDSHAKE TIMEOUT");

            if (!b_done)
                $display("ERROR: WRITE RESPONSE TIMEOUT");

            if (!aw_done || !w_done || !b_done)
                resp = 2'bxx;

        end
    endtask

    //=====================================================
    // AXI MASTER 0 READ TASK
    //=====================================================
    task axi_read;

        input [31:0] address;
        input [3:0] id;
        output [31:0] data;
        output [1:0] resp;

        integer timeout;
        reg ar_done;
        reg r_done;

        begin

            ar_done = 0;
            r_done  = 0;

            data = 32'hxxxxxxxx;
            resp = 2'bxx;

            // Drive read address
            @(negedge clk);

            m0_araddr  = address;
            m0_arid    = id;
            m0_arlen   = 0;
            m0_arsize  = 2;
            m0_arburst = 1;
            m0_arvalid = 1;

            timeout = 0;

            // Wait for AR handshake
            while (!ar_done && timeout < 100) begin

                @(posedge clk);

                if (m0_arvalid && m0_arready)
                    ar_done = 1;

                timeout = timeout + 1;

            end

            // Deassert ARVALID
            @(negedge clk);
            m0_arvalid = 0;

            // Wait for read data
            timeout = 0;

            while (!r_done && timeout < 100) begin

                @(posedge clk);

                if (m0_rvalid && m0_rready) begin

                    data = m0_rdata;
                    resp = m0_rresp;

                    // Verify read response ID
                    if (m0_rid !== id) begin
                        $display(
                            "ERROR: READ ID MISMATCH. Expected=%h Received=%h",
                            id, m0_rid
                        );
                        resp = 2'bxx;
                    end

                    r_done = 1;

                end

                timeout = timeout + 1;

            end

            if (!ar_done)
                $display("ERROR: READ ADDRESS HANDSHAKE TIMEOUT");

            if (!r_done)
                $display("ERROR: READ DATA TIMEOUT");

            if (!ar_done || !r_done) begin
                data = 32'hxxxxxxxx;
                resp = 2'bxx;
            end

        end
    endtask

    //=====================================================
    // WRITE -> READ SAME ADDRESS -> COMPARE
    //=====================================================
    task check_register;

        input [255:0] register_name;
        input [31:0] address;
        input [31:0] expected_data;

        reg [1:0] wr;
        reg [1:0] rd;
        reg [31:0] actual_data;

        begin

            transaction_id = transaction_id + 1'b1;

            $display("");
            $display("------------------------------------------------");
            $display("REGISTER     : %0s", register_name);
            $display("ADDRESS      : 0x%08h", address);
            $display("WRITE DATA   : 0x%08h", expected_data);
            $display("------------------------------------------------");

            // STEP 1: WRITE
            axi_write(
                address,
                expected_data,
                transaction_id,
                4'hF,
                wr
            );

            if (wr !== 2'b00) begin

                test_number = test_number + 1;
                failed = failed + 1;

                $display("FAIL: AXI WRITE RESPONSE");
                $display("BRESP = %b", wr);

            end
            else begin

                $display("WRITE RESPONSE: OKAY");

                // STEP 2: READ FROM THE SAME ADDRESS
                axi_read(
                    address,
                    transaction_id,
                    actual_data,
                    rd
                );

                // STEP 3: COMPARE READ DATA
                test_number = test_number + 1;

                if ((rd === 2'b00) &&
                    (actual_data === expected_data)) begin

                    passed = passed + 1;

                    $display("READ RESPONSE : OKAY");
                    $display("READ DATA     : 0x%08h", actual_data);
                    $display("EXPECTED DATA : 0x%08h", expected_data);
                    $display("RESULT        : PASS - DATA MATCH");

                end
                else begin

                    failed = failed + 1;

                    $display("RESULT        : FAIL");
                    $display("RRESP         : %b", rd);
                    $display("READ DATA     : 0x%08h", actual_data);
                    $display("EXPECTED DATA : 0x%08h", expected_data);

                    if (rd !== 2'b00)
                        $display("REASON        : READ RESPONSE NOT OKAY");
                    else
                        $display("REASON        : READ DATA MISMATCH");

                end

            end

            $display("------------------------------------------------");

        end
    endtask

    //=====================================================
    // MAIN TEST SEQUENCE
    //=====================================================
    initial begin

        passed = 0;
        failed = 0;
        test_number = 0;
        transaction_id = 0;

        initialize_signals();

        resetn = 0;

        $display("");
        $display("=================================================");
        $display("       AXI4 TO APB BRIDGE READBACK TEST");
        $display("=================================================");
        $display("AXI MASTERS    : 3");
        $display("ACTIVE MASTER  : MASTER 0");
        $display("APB PERIPHERALS: 6");
        $display("CLOCK          : 100 MHz");
        $display("=================================================");
        $display("TEST METHOD:");
        $display("1. Write data to peripheral register");
        $display("2. Read from exactly the same address");
        $display("3. Compare read data with written data");
        $display("=================================================");

        // Apply reset
        repeat (5) @(posedge clk);

        @(negedge clk);
        resetn = 1;

        repeat (5) @(posedge clk);

        //=================================================
        // 1. UART
        // BASE ADDRESS: 0x00000000
        //=================================================
        $display("");
        $display("============== UART READBACK TEST ==============");

        check_register(
            "UART CTRL",
            32'h00000000,
            32'h00000007
        );

        check_register(
            "UART BAUD",
            32'h00000004,
            32'h00000010
        );

        //=================================================
        // 2. SPI
        // BASE ADDRESS: 0x00010000
        //=================================================
        $display("");
        $display("============== SPI READBACK TEST ===============");

        check_register(
            "SPI CTRL",
            32'h00010000,
            32'h00000001
        );

        check_register(
            "SPI TXDATA",
            32'h00010004,
            32'h0000003C
        );

        //=================================================
        // 3. I2C
        // BASE ADDRESS: 0x00020000
        //
        // Register map:
        // CTRL       = 0x00
        // SLAVE_ADDR = 0x04
        // TXDATA     = 0x08
        // STATUS     = 0x0C
        // CLK_DIV    = 0x10
        //=================================================
        $display("");
        $display("============== I2C READBACK TEST ===============");

        check_register(
            "I2C CTRL",
            32'h00020000,
            32'h00000001
        );

        check_register(
            "I2C SLAVE ADDRESS",
            32'h00020004,
            32'h00000042
        );

        check_register(
            "I2C TXDATA",
            32'h00020008,
            32'h000000A5
        );

        check_register(
            "I2C CLOCK DIVIDER",
            32'h00020010,
            32'h00000008
        );

        //=================================================
        // 4. GPIO
        // BASE ADDRESS: 0x00030000
        //=================================================
        $display("");
        $display("============== GPIO READBACK TEST ==============");

        check_register(
            "GPIO OUTPUT",
            32'h00030000,
            32'hA5A55A5A
        );

        check_register(
            "GPIO DIRECTION",
            32'h00030004,
            32'hFFFFFFFF
        );

        //=================================================
        // 5. TIMER
        // BASE ADDRESS: 0x00040000
        //
        // Register map:
        // CTRL   = 0x00
        // LOAD   = 0x04
        // COUNT  = 0x08 (read-only / changing)
        // STATUS = 0x0C
        // IRQ_EN = 0x10
        //=================================================
        $display("");
        $display("============= TIMER READBACK TEST ==============");

        // Keep timer disabled
        check_register(
            "TIMER CTRL",
            32'h00040000,
            32'h00000000
        );

        check_register(
            "TIMER LOAD",
            32'h00040004,
            32'h00000100
        );

        check_register(
            "TIMER IRQ ENABLE",
            32'h00040010,
            32'h00000001
        );

        //=================================================
        // 6. PWM
        // BASE ADDRESS: 0x00050000
        //
        // Register map:
        // CTRL   = 0x00
        // PERIOD = 0x04
        // DUTY   = 0x08
        // COUNT  = 0x0C (changing)
        // STATUS = 0x10
        //=================================================
        $display("");
        $display("============== PWM READBACK TEST ===============");

        // Keep PWM disabled
        check_register(
            "PWM CTRL",
            32'h00050000,
            32'h00000000
        );

        check_register(
            "PWM PERIOD",
            32'h00050004,
            32'h000000FF
        );

        check_register(
            "PWM DUTY",
            32'h00050008,
            32'h0000007F
        );

        //=================================================
        // FINAL SUMMARY
        //=================================================
        repeat (5) @(posedge clk);

        $display("");
        $display("");
        $display("=================================================");
        $display("          AXI4 TO APB TEST SUMMARY");
        $display("=================================================");

        $display("TOTAL TESTS  : %0d", test_number);
        $display("TOTAL PASSED : %0d", passed);
        $display("TOTAL FAILED : %0d", failed);

        $display("=================================================");

        if (failed == 0 && passed == test_number) begin
            $display("OVERALL RESULT: PASS");
            $display("ALL REGISTER READBACK TESTS PASSED");
        end
        else begin
            $display("OVERALL RESULT: FAIL");
            $display("CHECK FAILED REGISTER TRANSACTIONS");
        end

        $display("=================================================");

        $finish;

    end

    //=====================================================
    // GLOBAL SIMULATION TIMEOUT
    //=====================================================
    initial begin

        #2000000;

        $display("");
        $display("=================================================");
        $display("ERROR: SIMULATION TIMEOUT");
        $display("=================================================");

        $finish;

    end

endmodule
