`timescale 1ns/1ps

module test_apb_gpio;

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

reg  [31:0] gpio_i;
    wire [31:0] gpio_o;
    wire [31:0] gpio_oe;
    wire irq;

integer errors;
    reg [31:0] read_value;

localparam GPIO_DIR        = 32'h00;
    localparam GPIO_OUT        = 32'h04;
    localparam GPIO_IN         = 32'h08;
    localparam GPIO_IRQ_EN     = 32'h0C;
    localparam GPIO_IRQ_STATUS = 32'h10;

apb_gpio dut (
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
        .gpio_i(gpio_i),
        .gpio_o(gpio_o),
        .gpio_oe(gpio_oe),
        .irq(irq)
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
            PADDR  = 0;
            PWDATA = 0;
            PSTRB  = 0;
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
            PWDATA = 0;
            PSTRB  = 0;

@(negedge PCLK);
            PENABLE = 1'b1;
            #1 data = PRDATA;

@(negedge PCLK);
            PSEL   = 1'b0;
            PENABLE = 1'b0;
            PADDR  = 0;
        end
    endtask

initial begin
        PRESETn = 1'b0;
        PSEL = 1'b0;
        PENABLE = 1'b0;
        PWRITE = 1'b0;
        PADDR = 0;
        PWDATA = 0;
        PSTRB = 0;
        gpio_i = 0;
        errors = 0;
        read_value = 0;

repeat (5) @(negedge PCLK);
        PRESETn = 1'b1;
        repeat (3) @(negedge PCLK);

$display("======================================");
        $display("           APB GPIO TEST");
        $display("======================================");

// TEST 1: Configure direction.
        $display("\nTEST 1: GPIO DIRECTION");
        apb_write(GPIO_DIR, 32'h0000000F, 4'b1111);
        repeat (2) @(negedge PCLK);

        apb_read(GPIO_DIR, read_value);

if (read_value !== 32'h0000000F) begin
            $display("FAIL: GPIO_DIR=%h", read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: GPIO_DIR=%h", read_value);

if (gpio_oe !== 32'h0000000F) begin
            $display("FAIL: GPIO_OE=%h", gpio_oe);
            errors = errors + 1;
        end
        else
            $display("PASS: GPIO output enables=%h", gpio_oe);

// TEST 2: Write output data.
        $display("\nTEST 2: GPIO OUTPUT");
        apb_write(GPIO_OUT, 32'h0000000A, 4'b1111);

if (gpio_o !== 32'h0000000A) begin
            $display("FAIL: GPIO_OUT=%h", gpio_o);
            errors = errors + 1;
        end
        else
            $display("PASS: GPIO_OUT=%h", gpio_o);

// TEST 3: Verify synchronized input.
        $display("\nTEST 3: GPIO INPUT");
        gpio_i = 32'h000000A5;
        repeat (4) @(negedge PCLK);

        apb_read(GPIO_IN, read_value);

if (read_value !== 32'h000000A5) begin
            $display("FAIL: GPIO_IN expected=000000A5 actual=%h",
                     read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: GPIO_IN=%h", read_value);

// TEST 4: Enable input-change interrupts.
        $display("\nTEST 4: GPIO INTERRUPT");
        apb_write(GPIO_IRQ_EN, 32'h00000001, 4'b1111);

// Clear any previous pending event before testing a new edge.
        apb_write(GPIO_IRQ_STATUS, 32'hFFFFFFFF, 4'b1111);
        repeat (3) @(negedge PCLK);

// Toggle input bit 0.
        gpio_i[0] = ~gpio_i[0];
        repeat (4) @(negedge PCLK);

        apb_read(GPIO_IRQ_STATUS, read_value);

if (read_value[0] !== 1'b1) begin
            $display("FAIL: GPIO IRQ status not set, STATUS=%h",
                     read_value);
            errors = errors + 1;
        end
        else
            $display("PASS: GPIO IRQ status=%h", read_value);

if (irq !== 1'b1) begin
            $display("FAIL: IRQ output not asserted");
            errors = errors + 1;
        end
        else
            $display("PASS: IRQ output asserted");

// TEST 5: Clear interrupt using write-one-to-clear.
        $display("\nTEST 5: CLEAR INTERRUPT");
        apb_write(GPIO_IRQ_STATUS, 32'h00000001, 4'b0001);
        repeat (2) @(negedge PCLK);

        apb_read(GPIO_IRQ_STATUS, read_value);

if (read_value[0] !== 1'b0) begin
            $display("FAIL: IRQ status did not clear");
            errors = errors + 1;
        end
        else
            $display("PASS: IRQ status cleared");

if (irq !== 1'b0) begin
            $display("FAIL: IRQ output remained asserted");
            errors = errors + 1;
        end
        else
            $display("PASS: IRQ output deasserted");

// TEST 6: Byte strobe.
        $display("\nTEST 6: BYTE STROBE");
        apb_write(GPIO_OUT, 32'h0000AA00, 4'b0010);

if (gpio_o !== 32'h0000AA0A) begin
            $display("FAIL: GPIO_OUT after byte write=%h", gpio_o);
            errors = errors + 1;
        end
        else
            $display("PASS: Byte strobe preserved other bytes");

// TEST 7: Invalid address.
        $display("\nTEST 7: INVALID ADDRESS");

@(negedge PCLK);
        PSEL = 1'b1;
        PENABLE = 1'b0;
        PWRITE = 1'b1;
        PADDR = 32'h00000014;
        PWDATA = 32'h12345678;
        PSTRB = 4'b1111;

@(negedge PCLK);
        PENABLE = 1'b1;

@(posedge PCLK);
        #1;

if (PSLVERR !== 1'b1) begin
            $display("FAIL: invalid address did not assert PSLVERR");
            errors = errors + 1;
        end
        else
            $display("PASS: invalid address rejected");

@(negedge PCLK);
        PSEL = 1'b0;
        PENABLE = 1'b0;
        PWRITE = 1'b0;
        PADDR = 0;
        PWDATA = 0;
        PSTRB = 0;

$display("\n======================================");
        if (errors == 0)
            $display("GPIO TESTS PASSED");
        else
            $display("GPIO TEST FAILED: %0d errors", errors);
        $display("======================================");

$finish;
    end

initial begin
        #100000;
        $display("FATAL: Testbench timeout");
        $finish;
    end

endmodule