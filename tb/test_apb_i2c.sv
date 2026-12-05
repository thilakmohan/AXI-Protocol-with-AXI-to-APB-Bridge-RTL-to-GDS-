
`timescale 1ns/1ps

module test_apb_i2c;

    reg PCLK;
    reg PRESETn;

    reg PSEL;
    reg PENABLE;
    reg PWRITE;
    reg [31:0] PADDR;
    reg [31:0] PWDATA;
    reg [3:0] PSTRB;

    wire [31:0] PRDATA;
    wire PREADY;
    wire PSLVERR;

    tri1 scl;
    tri1 sda;

    // External slave model pulls SDA low to acknowledge.
    reg slave_ack_low;
    assign sda = slave_ack_low ? 1'b0 : 1'bz;

    integer errors;
    reg [31:0] read_value;

    localparam CTRL       = 32'h00000000;
    localparam SLAVE_ADDR = 32'h00000004;
    localparam TXDATA     = 32'h00000008;
    localparam STATUS     = 32'h0000000C;
    localparam CLK_DIV    = 32'h00000010;

    localparam integer DIV_VALUE = 4;

    apb_i2c dut (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PSTRB(PSTRB),
        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),
        .scl(scl),
        .sda(sda)
    );

    initial begin
        PCLK = 1'b0;
        forever #5 PCLK = ~PCLK;
    end

    task apb_write;
        input [31:0] address;
        input [31:0] data;
        input [3:0] strb;
        begin
            @(negedge PCLK);
            PSEL = 1'b1;
            PENABLE = 1'b0;
            PWRITE = 1'b1;
            PADDR = address;
            PWDATA = data;
            PSTRB = strb;

            @(negedge PCLK);
            PENABLE = 1'b1;

            @(negedge PCLK);
            PSEL = 1'b0;
            PENABLE = 1'b0;
            PWRITE = 1'b0;
            PADDR = 0;
            PWDATA = 0;
            PSTRB = 0;
        end
    endtask

    task apb_read;
        input [31:0] address;
        output [31:0] data;
        begin
            @(negedge PCLK);
            PSEL = 1'b1;
            PENABLE = 1'b0;
            PWRITE = 1'b0;
            PADDR = address;
            PWDATA = 0;
            PSTRB = 0;

            @(negedge PCLK);
            PENABLE = 1'b1;
            #1 data = PRDATA;

            @(negedge PCLK);
            PSEL = 1'b0;
            PENABLE = 1'b0;
            PADDR = 0;
        end
    endtask

    task wait_for_done;
        integer timeout;
        reg finished;
        begin
            timeout = 0;
            finished = 1'b0;

            while (timeout < 500 && !finished) begin
                @(negedge PCLK);
                apb_read(STATUS, read_value);

                if (read_value[1] === 1'b1)
                    finished = 1'b1;

                timeout = timeout + 1;
            end

            if (!finished) begin
                $display("FAIL: I2C transfer timed out");
                errors = errors + 1;
            end
            else begin
                $display("PASS: I2C transfer completed");
            end
        end
    endtask

    // Record START and STOP conditions.
    always @(negedge sda) begin
        if (scl === 1'b1)
            $display("BUS: START condition observed at %0t", $time);
    end

    always @(posedge sda) begin
        if (scl === 1'b1)
            $display("BUS: STOP condition observed at %0t", $time);
    end

    initial begin
        PRESETn = 1'b0;
        PSEL = 1'b0;
        PENABLE = 1'b0;
        PWRITE = 1'b0;
        PADDR = 0;
        PWDATA = 0;
        PSTRB = 0;
        slave_ack_low = 1'b0;
        errors = 0;
        read_value = 0;

        repeat (5) @(negedge PCLK);
        PRESETn = 1'b1;
        repeat (2) @(negedge PCLK);

        $display("======================================");
        $display("           APB I2C TEST");
        $display("======================================");

        // TEST 1: Clock divider.
        $display("\nTEST 1: CLOCK DIVIDER");
        apb_write(CLK_DIV, DIV_VALUE, 4'b0011);
        apb_read(CLK_DIV, read_value);

        if (read_value[15:0] !== DIV_VALUE) begin
            $display("FAIL: CLK_DIV=%h", read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: CLK_DIV=%0d", read_value[15:0]);

        // TEST 2: Slave address.
        $display("\nTEST 2: SLAVE ADDRESS");
        apb_write(SLAVE_ADDR, 32'h42, 4'b0001);
        apb_read(SLAVE_ADDR, read_value);

        if (read_value[6:0] !== 7'h42) begin
            $display("FAIL: SLAVE_ADDR=%h", read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: SLAVE_ADDR=0x%02h", read_value[6:0]);

        // TEST 3: Enable I2C.
        $display("\nTEST 3: ENABLE I2C");
        apb_write(CTRL, 32'h1, 4'b0001);
        apb_read(CTRL, read_value);

        if (read_value[0] !== 1'b1) begin
            $display("FAIL: I2C enable bit not set");
            errors = errors + 1;
        end
        else
            $display("PASS: I2C enabled");

        // TEST 4: Write transaction with slave ACK.
        // Hold SDA low during the two ACK slots.
        $display("\nTEST 4: WRITE TRANSACTION WITH ACK");

        fork
            begin
                // Wait for the address ACK slot, then keep SDA low
                // through the data ACK slot.
                wait (dut.state == dut.ACK);
                slave_ack_low = 1'b1;

                wait (dut.state == dut.STOP);
                slave_ack_low = 1'b0;
            end

            begin
                apb_write(TXDATA, 32'hA5, 4'b0001);
            end
        join

        wait_for_done();

        apb_read(STATUS, read_value);
        if (read_value[2] !== 1'b0) begin
            $display("FAIL: ACK error set with slave ACK");
            errors = errors + 1;
        end
        else
            $display("PASS: ACK status indicates no error");
        
        // TEST 5: Write transaction without slave ACK.
        $display("\nTEST 5: NACK DETECTION");
        apb_write(TXDATA, 32'h5A, 4'b0001);
        wait_for_done();

        apb_read(STATUS, read_value);
        if (read_value[2] !== 1'b1) begin
            $display("FAIL: NACK was not detected");
            errors = errors + 1;
        end
        else
            $display("PASS: NACK detected");

        // TEST 6: Reject zero clock divider.
        $display("\nTEST 6: INVALID CLOCK DIVIDER");

        @(negedge PCLK);
        PSEL = 1'b1;
        PENABLE = 1'b0;
        PWRITE = 1'b1;
        PADDR = CLK_DIV;
        PWDATA = 0;
        PSTRB = 4'b0011;

        @(negedge PCLK);
        PENABLE = 1'b1;

        @(posedge PCLK);
        #1;

        if (PSLVERR !== 1'b1) begin
            $display("FAIL: zero divider not rejected");
            errors = errors + 1;
        end
        else
            $display("PASS: zero divider rejected");

        @(negedge PCLK);
        PSEL = 1'b0;
        PENABLE = 1'b0;
        PWRITE = 1'b0;
        PADDR = 0;
        PWDATA = 0;
        PSTRB = 0;

        $display("\n======================================");
        if (errors == 0)
            $display("I2C TESTS PASSED");
        else
            $display("I2C TEST FAILED: %0d errors", errors);
        $display("======================================");

        $finish;
    end

    initial begin
        #500000;
        $display("FATAL: Testbench timeout");
        $finish;
    end

endmodule
