`timescale 1ns/1ps

module test_apb_uart;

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

reg rx;
    wire tx;

integer errors;
    integer i;
    reg [31:0] read_value;
    reg [7:0] tx_expected;

localparam integer BIT_CYCLES = 8;
    localparam integer BIT_TIME_NS = BIT_CYCLES * 10;

apb_uart dut (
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
        .rx(rx),
        .tx(tx)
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
            PADDR = 32'b0;
            PWDATA = 32'b0;
            PSTRB = 4'b0;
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
            PWDATA = 32'b0;
            PSTRB = 4'b0;

@(negedge PCLK);
            PENABLE = 1'b1;
            #1 data = PRDATA;

@(negedge PCLK);
            PSEL = 1'b0;
            PENABLE = 1'b0;
            PADDR = 32'b0;
        end
    endtask

task send_rx_byte;
        input [7:0] data;
        integer j;
        begin
            // Start bit
            @(negedge PCLK);
            rx = 1'b0;
            #(BIT_TIME_NS);

// Least-significant bit first
            for (j = 0; j<8; j = j + 1) begin
                rx = data[j];
                #(BIT_TIME_NS);
            end

// Stop bit
            rx = 1'b1;
            #(BIT_TIME_NS);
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
        rx = 1'b1;
        errors = 0;
        read_value = 0;
        tx_expected = 8'hA5;

repeat (5) @(negedge PCLK);
        PRESETn = 1'b1;
        repeat (2) @(negedge PCLK);

$display("======================================");
        $display("          APB UART TEST");
        $display("======================================");

// TEST 1: Program baud divider
        $display("\nTEST 1: BAUD DIVIDER");
        apb_write(32'h00000004, BIT_CYCLES, 4'b0011);
        apb_read(32'h00000004, read_value);

if (read_value[15:0] !== BIT_CYCLES) begin
            $display("FAIL: BAUD_DIV=%h", read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: BAUD_DIV=%0d", read_value[15:0]);

// TEST 2: Enable UART, TX and RX
        $display("\nTEST 2: CONTROL REGISTER");
        apb_write(32'h00000000, 32'h00000007, 4'b0001);
        apb_read(32'h00000000, read_value);

if (read_value[2:0] !== 3'b111) begin
            $display("FAIL: CTRL=%h", read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: UART, TX and RX enabled");

// TEST 3: UART TX waveform
        $display("\nTEST 3: TRANSMITTER");
        apb_write(32'h0000000C, tx_expected, 4'b0001);

// Sample start bit near its center.
        #(BIT_TIME_NS / 2);

if (tx !== 1'b0) begin
            $display("FAIL: TX start bit=%b", tx);
            errors = errors + 1;
        end
        else
            $display("PASS: TX start bit");

// Sample each data bit near its center.
        for (i = 0; i<8; i = i + 1) begin
            #(BIT_TIME_NS);

if (tx !== tx_expected[i]) begin
                $display("FAIL: TX bit %0d expected=%b actual=%b",
                         i, tx_expected[i], tx);
                errors = errors + 1;
            end
        end

// Stop bit
        #(BIT_TIME_NS);
        if (tx !== 1'b1) begin
            $display("FAIL: TX stop bit=%b", tx);
            errors = errors + 1;
        end
        else
            $display("PASS: TX stop bit");

#(BIT_TIME_NS);
        $display("TX waveform check complete");

// TEST 4: UART RX waveform
        $display("\nTEST 4: RECEIVER");
        send_rx_byte(8'h3C);

// Allow synchronizer and receiver state machine to settle.
        repeat (3) @(negedge PCLK);

apb_read(32'h00000008, read_value);
        if (read_value[1] !== 1'b1) begin
            $display("FAIL: RX valid flag not set; STATUS=%h",
                     read_value);
            errors = errors + 1;
        end
        else begin
            apb_read(32'h00000010, read_value);

if (read_value[7:0] !== 8'h3C) begin
                $display("FAIL: RXDATA expected=3C actual=%h",
                         read_value[7:0]);
                errors = errors + 1;
            end
            else
                $display("PASS: RXDATA=3C");
        end

// TEST 5: Invalid register access
        $display("\nTEST 5: INVALID REGISTER");

apb_write(32'h00000014, 32'h12345678, 4'b1111);
        repeat (1) @(negedge PCLK);

if (PSLVERR !== 1'b0) begin
            // PSLVERR is registered and may clear after access.
            $display("INFO: PSLVERR pulse observed after invalid write");
        end

apb_read(32'h00000014, read_value);
        $display("INFO: Invalid-address read data=%h", read_value);

$display("\n======================================");
        if (errors == 0)
            $display("UART TESTS PASSED");
        else
            $display("UART TEST FAILED: %0d errors", errors);
        $display("======================================");

$finish;
    end

initial begin
        #100000;
        $display("FATAL: Testbench timeout");
        $finish;
    end

endmodule