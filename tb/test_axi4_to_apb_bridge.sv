
`timescale 1ns/1ps

module test_axi4_to_apb_bridge;

    reg clk;
    reg resetn;

    // AXI WRITE ADDRESS
    reg [31:0] s_awaddr;
    reg [5:0]  s_awid;
    reg [7:0]  s_awlen;
    reg [1:0]  s_awsize;
    reg [1:0]  s_awburst;
    reg        s_awvalid;
    wire       s_awready;

    // AXI WRITE DATA
    reg [31:0] s_wdata;
    reg [3:0]  s_wstrb;
    reg        s_wlast;
    reg        s_wvalid;
    wire       s_wready;

    // AXI WRITE RESPONSE
    wire [5:0] s_bid;
    wire [1:0] s_bresp;
    wire       s_bvalid;
    reg        s_bready;

    // AXI READ ADDRESS
    reg [31:0] s_araddr;
    reg [5:0]  s_arid;
    reg [7:0]  s_arlen;
    reg [1:0]  s_arsize;
    reg [1:0]  s_arburst;
    reg        s_arvalid;
    wire       s_arready;

    // AXI READ DATA
    wire [5:0]  s_rid;
    wire [31:0] s_rdata;
    wire [1:0]  s_rresp;
    wire        s_rlast;
    wire        s_rvalid;
    reg         s_rready;

    // APB INTERFACE
    wire [31:0] paddr;
    wire        psel;
    wire        penable;
    wire        pwrite;
    wire [31:0] pwdata;
    wire [3:0]  pstrb;

    reg [31:0] prdata;
    reg        pready;
    reg        pslverr;

    // APB REGISTER MODEL
    reg [31:0] apb_register;

    integer errors;
    integer timeout_count;

    // DUT
    axi4_to_apb_bridge dut (
        .clk(clk),
        .resetn(resetn),

        .s_awaddr(s_awaddr),
        .s_awid(s_awid),
        .s_awlen(s_awlen),
        .s_awsize(s_awsize),
        .s_awburst(s_awburst),
        .s_awvalid(s_awvalid),
        .s_awready(s_awready),

        .s_wdata(s_wdata),
        .s_wstrb(s_wstrb),
        .s_wlast(s_wlast),
        .s_wvalid(s_wvalid),
        .s_wready(s_wready),

        .s_bid(s_bid),
        .s_bresp(s_bresp),
        .s_bvalid(s_bvalid),
        .s_bready(s_bready),

        .s_araddr(s_araddr),
        .s_arid(s_arid),
        .s_arlen(s_arlen),
        .s_arsize(s_arsize),
        .s_arburst(s_arburst),
        .s_arvalid(s_arvalid),
        .s_arready(s_arready),

        .s_rid(s_rid),
        .s_rdata(s_rdata),
        .s_rresp(s_rresp),
        .s_rlast(s_rlast),
        .s_rvalid(s_rvalid),
        .s_rready(s_rready),

        .paddr(paddr),
        .psel(psel),
        .penable(penable),
        .pwrite(pwrite),
        .pwdata(pwdata),
        .pstrb(pstrb),

        .prdata(prdata),
        .pready(pready),
        .pslverr(pslverr)
    );

    // CLOCK: 100 MHz
    always #5 clk = ~clk;

    // APB REGISTER MODEL
    // Writes occur only during the APB access phase.
    always @(posedge clk or negedge resetn) begin
        if (!resetn) begin
            apb_register <= 32'b0;
        end
        else if (psel && penable && pready &&
                 pwrite && !pslverr) begin

            if (pstrb[0])
                apb_register[7:0] <= pwdata[7:0];

            if (pstrb[1])
                apb_register[15:8] <= pwdata[15:8];

            if (pstrb[2])
                apb_register[23:16] <= pwdata[23:16];

            if (pstrb[3])
                apb_register[31:24] <= pwdata[31:24];
        end
    end

    // APB READ DATA
    always @(*) begin
        pready  = 1'b1;
        pslverr = 1'b0;
        prdata  = apb_register;
    end

    // -----------------------------------------------------
    // TASK: AXI WRITE TRANSACTION
    // -----------------------------------------------------
    task axi_write;
        input [31:0] address;
        input [5:0]  id;
        input [31:0] data;

        begin
            $display("\nAXI WRITE: ADDR=%h DATA=%h ID=%h",
                     address, data, id);

            // Present AW and W together.
            @(negedge clk);

            s_awaddr  = address;
            s_awid    = id;
            s_awlen   = 8'd0;
            s_awsize  = 2'b10;
            s_awburst = 2'b01;
            s_awvalid = 1'b1;

            s_wdata   = data;
            s_wstrb   = 4'b1111;
            s_wlast   = 1'b1;
            s_wvalid  = 1'b1;

            // Wait until both channels have handshaken.
            timeout_count = 0;

            while (!(s_awready && s_wready)) begin
                @(negedge clk);
                timeout_count = timeout_count + 1;

                if (timeout_count > 20) begin
                    $display("FAIL: AW/W handshake timeout");
                    errors = errors + 1;
                    s_awvalid = 1'b0;
                    s_wvalid = 1'b0;
                    disable axi_write;
                end
            end

            // Handshake at the next rising edge.
            @(posedge clk);
            #1;

            s_awvalid = 1'b0;
            s_wvalid  = 1'b0;

            // Wait for write response.
            timeout_count = 0;

            while (s_bvalid !== 1'b1) begin
                @(negedge clk);
                timeout_count = timeout_count + 1;

                if (timeout_count > 30) begin
                    $display("FAIL: B response timeout");
                    errors = errors + 1;
                    disable axi_write;
                end
            end

            #1;

            if (s_bid !== id || s_bresp !== 2'b00) begin
                $display("FAIL: BID=%h BRESP=%b",
                         s_bid, s_bresp);
                errors = errors + 1;
            end
            else begin
                $display("PASS: B response ID=%h RESP=OKAY",
                         s_bid);
            end

            // Accept response.
            @(negedge clk);
            s_bready = 1'b1;

            @(posedge clk);
            #1;
            s_bready = 1'b0;

            @(negedge clk);
        end
    endtask

    // -----------------------------------------------------
    // TASK: AXI READ TRANSACTION
    // -----------------------------------------------------
    task axi_read;
        input [31:0] address;
        input [5:0]  id;
        input [31:0] expected_data;

        begin
            $display("\nAXI READ: ADDR=%h ID=%h",
                     address, id);

            @(negedge clk);

            s_araddr  = address;
            s_arid    = id;
            s_arlen   = 8'd0;
            s_arsize  = 2'b10;
            s_arburst = 2'b01;
            s_arvalid = 1'b1;

            timeout_count = 0;

            while (s_arready !== 1'b1) begin
                @(negedge clk);
                timeout_count = timeout_count + 1;

                if (timeout_count > 20) begin
                    $display("FAIL: AR handshake timeout");
                    errors = errors + 1;
                    s_arvalid = 1'b0;
                    disable axi_read;
                end
            end

            @(posedge clk);
            #1;
            s_arvalid = 1'b0;

            // Wait for read response.
            timeout_count = 0;

            while (s_rvalid !== 1'b1) begin
                @(negedge clk);
                timeout_count = timeout_count + 1;

                if (timeout_count > 30) begin
                    $display("FAIL: R response timeout");
                    errors = errors + 1;
                    disable axi_read;
                end
            end

            #1;

            if (s_rid !== id ||
                s_rdata !== expected_data ||
                s_rresp !== 2'b00 ||
                s_rlast !== 1'b1) begin

                $display(
                    "FAIL: RID=%h DATA=%h RESP=%b LAST=%b",
                    s_rid, s_rdata, s_rresp, s_rlast
                );

                errors = errors + 1;
            end
            else begin
                $display(
                    "PASS: RID=%h DATA=%h RESP=OKAY LAST=1",
                    s_rid, s_rdata
                );
            end

            // Accept read response.
            @(negedge clk);
            s_rready = 1'b1;

            @(posedge clk);
            #1;
            s_rready = 1'b0;

            @(negedge clk);
        end
    endtask

    // -----------------------------------------------------
    // MAIN TEST
    // -----------------------------------------------------
    initial begin
        clk = 1'b0;
        resetn = 1'b0;
        errors = 0;
        timeout_count = 0;

        s_awaddr = 0;
        s_awid = 0;
        s_awlen = 0;
        s_awsize = 0;
        s_awburst = 0;
        s_awvalid = 0;

        s_wdata = 0;
        s_wstrb = 0;
        s_wlast = 0;
        s_wvalid = 0;

        s_bready = 0;

        s_araddr = 0;
        s_arid = 0;
        s_arlen = 0;
        s_arsize = 0;
        s_arburst = 0;
        s_arvalid = 0;

        s_rready = 0;

        apb_register = 0;

        $display("======================================");
        $display(" AXI4-TO-APB BRIDGE TEST");
        $display("======================================");

        repeat (3) @(posedge clk);
        @(negedge clk);
        resetn = 1'b1;

        // TEST 1: Full-word write
        $display("\nTEST 1: AXI WRITE TO APB");
        axi_write(32'h00000020, 6'h03, 32'hAABBCCDD);

        if (apb_register !== 32'hAABBCCDD) begin
            $display("FAIL: APB register=%h", apb_register);
            errors = errors + 1;
        end
        else begin
            $display("PASS: APB register stored AABBCCDD");
        end

        // TEST 2: Read back the same register
        $display("\nTEST 2: AXI READ FROM APB");
        axi_read(32'h00000020, 6'h12, 32'hAABBCCDD);

        // TEST 3: Byte-strobe write
        $display("\nTEST 3: BYTE STROBE WRITE");
        axi_write(32'h00000020, 6'h04, 32'h11223344);

        if (apb_register !== 32'h11223344) begin
            $display("FAIL: Full-word byte-strobe check: %h",
                     apb_register);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Full-word strobe write");
        end

        // TEST 4: Read updated value
        $display("\nTEST 4: READ UPDATED REGISTER");
        axi_read(32'h00000020, 6'h05, 32'h11223344);

        $display("\n======================================");

        if (errors == 0)
            $display("ALL AXI-TO-APB TESTS PASSED");
        else
            $display("TEST FAILED: %0d errors", errors);

        $display("======================================");
        $finish;
    end

    // Global timeout
    initial begin
        #10000;
        $display("ERROR: GLOBAL TESTBENCH TIMEOUT");
        $finish;
    end

endmodule
