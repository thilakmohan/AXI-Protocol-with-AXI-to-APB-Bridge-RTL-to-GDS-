
`timescale 1ns/1ps

module test_apb_spi;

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

    wire sclk;
    wire mosi;
    reg  miso;
    wire cs_n;

    integer errors;
    reg [31:0] read_value;
    reg [7:0] received_byte;

    localparam CTRL   = 32'h00000000;
    localparam CLKDIV = 32'h00000004;
    localparam STATUS = 32'h00000008;
    localparam TXDATA = 32'h0000000C;
    localparam RXDATA = 32'h00000010;
    localparam CSREG  = 32'h00000014;

    localparam integer DIV_VALUE = 4;

    apb_spi dut (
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
        .sclk(sclk),
        .mosi(mosi),
        .miso(miso),
        .cs_n(cs_n)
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
            PSEL   = 1'b1;
            PENABLE = 1'b0;
            PWRITE = 1'b1;
            PADDR  = address;
            PWDATA = data;
            PSTRB  = strb;

            @(negedge PCLK);
            PENABLE = 1'b1;

            @(negedge PCLK);
            PSEL   = 1'b0;
            PENABLE = 1'b0;
            PWRITE = 1'b0;
            PADDR  = 32'b0;
            PWDATA = 32'b0;
            PSTRB  = 4'b0;
        end
    endtask

    task apb_read;
        input [31:0] address;
        output [31:0] data;
        begin
            @(negedge PCLK);
            PSEL   = 1'b1;
            PENABLE = 1'b0;
            PWRITE = 1'b0;
            PADDR  = address;
            PWDATA = 32'b0;
            PSTRB  = 4'b0;

            @(negedge PCLK);
            PENABLE = 1'b1;
            #1 data = PRDATA;

            @(negedge PCLK);
            PSEL   = 1'b0;
            PENABLE = 1'b0;
            PADDR  = 32'b0;
        end
    endtask

    // Check Mode 0 MOSI data on rising SCLK edges.
    // The current RTL changes MOSI at the falling edge.
    task check_spi_tx;
        input [7:0] expected;
        integer bit_index;
        begin
            bit_index = 7;

            while (bit_index >= 0) begin
                @(posedge sclk);
                #1;

                if (mosi !== expected[bit_index]) begin
                    $display(
                        "FAIL: MOSI bit %0d expected=%b actual=%b",
                        bit_index, expected[bit_index], mosi
                    );
                    errors = errors + 1;
                end
                else begin
                    $display(
                        "PASS: MOSI bit %0d = %b",
                        bit_index, mosi
                    );
                end

                bit_index = bit_index - 1;
            end
        end
    endtask

    // Drive an incoming byte MSB first for SPI Mode 0.
    // MISO changes on falling edges and is sampled on rising edges.
task drive_spi_rx;
    input [7:0] data;
    integer bit_index;
    begin
        // Set the MSB before the first rising SCLK edge.
        miso = data[7];


// Change subsequent bits on falling edges.
for (bit_index = 6; bit_index >= 0;
bit_index = bit_index - 1) begin
@(negedge sclk);
miso = data[bit_index];
end
end
endtask

    initial begin
        PRESETn = 1'b0;
        PSEL = 1'b0;
        PENABLE = 1'b0;
        PWRITE = 1'b0;
        PADDR = 32'b0;
        PWDATA = 32'b0;
        PSTRB = 4'b0;
        miso = 1'b0;
        errors = 0;
        read_value = 0;
        received_byte = 8'h3C;

        repeat (5) @(negedge PCLK);
        PRESETn = 1'b1;
        repeat (2) @(negedge PCLK);

        $display("======================================");
        $display("           APB SPI TEST");
        $display("======================================");

        // TEST 1: Program clock divider.
        $display("\nTEST 1: CLOCK DIVIDER");
        apb_write(CLKDIV, DIV_VALUE, 4'b0011);
        apb_read(CLKDIV, read_value);

        if (read_value[15:0] !== DIV_VALUE) begin
            $display("FAIL: CLKDIV expected=%0d actual=%0d",
                     DIV_VALUE, read_value[15:0]);
            errors = errors + 1;
        end
        else
            $display("PASS: CLKDIV=%0d", read_value[15:0]);

        // TEST 2: Configure Mode 0, enable SPI and chip select.
        $display("\nTEST 2: SPI CONFIGURATION");
        apb_write(CTRL, 32'h00000001, 4'b0001);
        apb_write(CSREG, 32'h00000001, 4'b0001);

        apb_read(CTRL, read_value);
        if (read_value[2:0] !== 3'b001) begin
            $display("FAIL: CTRL=%h", read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: SPI enabled in Mode 0");

        apb_read(CSREG, read_value);
        if (read_value[0] !== 1'b1) begin
            $display("FAIL: CS enable register=%h", read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: Chip-select enabled");

        // TEST 3: Transmit 0xA5 and check MOSI.
        $display("\nTEST 3: SPI TRANSMISSION");
        fork
            begin
                check_spi_tx(8'hA5);
            end

            begin
                apb_write(TXDATA, 32'h000000A5, 4'b0001);
            end
        join

        // Allow transfer state machine to finish.
        repeat (4 * DIV_VALUE + 4) @(negedge PCLK);

        apb_read(STATUS, read_value);
        if (read_value[1] !== 1'b1) begin
            $display("FAIL: transfer-done flag not set, STATUS=%h",
                     read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: transfer-done flag set");

        if (cs_n !== 1'b1) begin
            $display("FAIL: CS_N did not return inactive");
            errors = errors + 1;
        end
        else
            $display("PASS: CS_N returned inactive");

        // TEST 4: Receive data.
        // This test exposes receive timing/shift issues in the current RTL.
        $display("\nTEST 4: SPI RECEIVER");
        miso = 1'b0;

        fork
            begin
                drive_spi_rx(received_byte);
            end

            begin
                apb_write(TXDATA, 32'h00000000, 4'b0001);
            end
        join

        repeat (4 * DIV_VALUE + 4) @(negedge PCLK);
        apb_read(RXDATA, read_value);

        if (read_value[7:0] !== received_byte) begin
            $display("FAIL: RXDATA expected=%h actual=%h",
                     received_byte, read_value[7:0]);
            errors = errors + 1;
        end
        else
            $display("PASS: RXDATA=%h", read_value[7:0]);

        // TEST 5: Reject a zero divider.
        $display("\nTEST 5: INVALID CLOCK DIVIDER");
        apb_write(CLKDIV, 32'h00000000, 4'b0011);

        // PSLVERR is registered by the DUT, so sample near access.
        @(negedge PCLK);
        PSEL = 1'b1;
        PENABLE = 1'b0;
        PWRITE = 1'b1;
        PADDR = CLKDIV;
        PWDATA = 32'h00000000;
        PSTRB = 4'b0011;

        @(negedge PCLK);
        PENABLE = 1'b1;
        @(posedge PCLK);
        #1;

        if (PSLVERR !== 1'b1) begin
            $display("FAIL: zero divider did not assert PSLVERR");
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
            $display("SPI TESTS PASSED");
        else
            $display("SPI TEST FAILED: %0d errors", errors);
        $display("======================================");

        $finish;
    end

    initial begin
        #200000;
        $display("FATAL: Testbench timeout");
        $finish;
    end

endmodule
