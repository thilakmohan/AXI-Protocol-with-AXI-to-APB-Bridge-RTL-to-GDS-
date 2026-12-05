
`timescale 1ns/1ps

module test_axi4_aw_router;

    reg clk;
    reg resetn;
    reg aw_enable;

    reg [95:0] m_awaddr;
    reg [11:0] m_awid;
    reg [23:0] m_awlen;
    reg [5:0] m_awsize;
    reg [5:0] m_awburst;
    reg [2:0] m_awlock;
    reg [11:0] m_awcache;
    reg [8:0] m_awprot;
    reg [2:0] m_awvalid;

    wire [2:0] m_awready;

    wire [31:0] s_awaddr;
    wire [5:0] s_awid;
    wire [7:0] s_awlen;
    wire [1:0] s_awsize;
    wire [1:0] s_awburst;
    wire s_awlock;
    wire [3:0] s_awcache;
    wire [2:0] s_awprot;
    wire s_awvalid;
    reg s_awready;

    wire aw_accept;
    wire [2:0] aw_owner;

    integer errors;

    axi4_aw_router dut (
        .clk(clk),
        .resetn(resetn),
        .aw_enable(aw_enable),
        .m_awaddr(m_awaddr),
        .m_awid(m_awid),
        .m_awlen(m_awlen),
        .m_awsize(m_awsize),
        .m_awburst(m_awburst),
        .m_awlock(m_awlock),
        .m_awcache(m_awcache),
        .m_awprot(m_awprot),
        .m_awvalid(m_awvalid),
        .m_awready(m_awready),
        .s_awaddr(s_awaddr),
        .s_awid(s_awid),
        .s_awlen(s_awlen),
        .s_awsize(s_awsize),
        .s_awburst(s_awburst),
        .s_awlock(s_awlock),
        .s_awcache(s_awcache),
        .s_awprot(s_awprot),
        .s_awvalid(s_awvalid),
        .s_awready(s_awready),
        .aw_accept(aw_accept),
        .aw_owner(aw_owner)
    );

    always #5 clk = ~clk;

    task check_address;
        input [31:0] expected_addr;
        input [5:0] expected_id;
        input [2:0] expected_ready;
        begin
            #1;
            if ((s_awaddr !== expected_addr) ||
                (s_awid !== expected_id) ||
                (m_awready !== expected_ready) ||
                (s_awvalid !== 1'b1)) begin
                $display("FAIL: addr=%h id=%h valid=%b ready=%b",
                         s_awaddr, s_awid, s_awvalid, m_awready);
                $display("Expected: addr=%h id=%h ready=%b",
                         expected_addr, expected_id, expected_ready);
                errors = errors + 1;
            end
            else begin
                $display("PASS: addr=%h id=%h ready=%b",
                         s_awaddr, s_awid, m_awready);
            end
        end
    endtask

    task release_grant;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    initial begin
        clk = 0;
        resetn = 0;
        aw_enable = 1;
        m_awaddr = 0;
        m_awid = 0;
        m_awlen = 0;
        m_awsize = 0;
        m_awburst = 0;
        m_awlock = 0;
        m_awcache = 0;
        m_awprot = 0;
        m_awvalid = 0;
        s_awready = 0;
        errors = 0;

        $display("================================");
        $display(" AXI4 AW ROUTER TEST");
        $display("================================");

        repeat (2) @(posedge clk);
        resetn = 1;

        // Master 0
        @(negedge clk);
        m_awaddr[31:0] = 32'h00000020;
        m_awid[3:0] = 4'h3;
        m_awvalid = 3'b001;

        wait (s_awvalid == 1'b1);
        check_address(32'h00000020, 6'h03, 3'b000);

        s_awready = 1;
        #1;
        if (m_awready !== 3'b001) begin
            $display("FAIL: Master 0 ready");
            errors = errors + 1;
        end
        else $display("PASS: Master 0 ready");

        @(posedge clk);
        #1;
        s_awready = 0;
        m_awvalid = 0;

        // Master 1
        @(negedge clk);
        m_awaddr[63:32] = 32'h00010010;
        m_awid[7:4] = 4'h5;
        m_awvalid = 3'b010;

        wait (s_awvalid == 1'b1);
        check_address(32'h00010010, 6'h15, 3'b000);

        s_awready = 1;
        #1;
        if (m_awready !== 3'b010) begin
            $display("FAIL: Master 1 ready");
            errors = errors + 1;
        end
        else $display("PASS: Master 1 ready");

        @(posedge clk);
        #1;
        s_awready = 0;
        m_awvalid = 0;

        // Master 2
        @(negedge clk);
        m_awaddr[95:64] = 32'h00020040;
        m_awid[11:8] = 4'h9;
        m_awvalid = 3'b100;

        wait (s_awvalid == 1'b1);
        check_address(32'h00020040, 6'h29, 3'b000);

        s_awready = 1;
        #1;
        if (m_awready !== 3'b100) begin
            $display("FAIL: Master 2 ready");
            errors = errors + 1;
        end
        else $display("PASS: Master 2 ready");

        @(posedge clk);
        #1;
        s_awready = 0;
        m_awvalid = 0;

        repeat (2) @(posedge clk);

        if (errors == 0)
            $display("AW ROUTER TEST PASSED");
        else
            $display("AW ROUTER TEST FAILED: %0d errors", errors);

        $finish;
    end

endmodule
