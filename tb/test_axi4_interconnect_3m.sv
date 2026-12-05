
`timescale 1ns/1ps

module test_axi4_interconnect_3m;

    reg clk;
    reg resetn;

    // Master AW
    reg [95:0] m_awaddr;
    reg [11:0] m_awid;
    reg [23:0] m_awlen;
    reg [5:0] m_awsize, m_awburst;
    reg [2:0] m_awlock;
    reg [11:0] m_awcache;
    reg [8:0] m_awprot;
    reg [2:0] m_awvalid;
    wire [2:0] m_awready;

    // Master W
    reg [95:0] m_wdata;
    reg [11:0] m_wstrb;
    reg [2:0] m_wlast, m_wvalid;
    wire [2:0] m_wready;

    // Master B
    wire [11:0] m_bid;
    wire [5:0] m_bresp;
    wire [2:0] m_bvalid;
    reg [2:0] m_bready;

    // Master AR
    reg [95:0] m_araddr;
    reg [11:0] m_arid;
    reg [23:0] m_arlen;
    reg [5:0] m_arsize, m_arburst;
    reg [2:0] m_arlock;
    reg [11:0] m_arcache;
    reg [8:0] m_arprot;
    reg [2:0] m_arvalid;
    wire [2:0] m_arready;

    // Master R
    wire [11:0] m_rid;
    wire [95:0] m_rdata;
    wire [5:0] m_rresp;
    wire [2:0] m_rlast, m_rvalid;
    reg [2:0] m_rready;

    // Slave AW
    wire [31:0] s_awaddr;
    wire [5:0] s_awid;
    wire [7:0] s_awlen;
    wire [1:0] s_awsize, s_awburst;
    wire s_awlock;
    wire [3:0] s_awcache;
    wire [2:0] s_awprot;
    wire s_awvalid;
    reg s_awready;

    // Slave W
    wire [31:0] s_wdata;
    wire [3:0] s_wstrb;
    wire s_wlast, s_wvalid;
    reg s_wready;

    // Slave B
    reg [5:0] s_bid;
    reg [1:0] s_bresp;
    reg s_bvalid;
    wire s_bready;

    // Slave AR
    wire [31:0] s_araddr;
    wire [5:0] s_arid;
    wire [7:0] s_arlen;
    wire [1:0] s_arsize, s_arburst;
    wire s_arlock;
    wire [3:0] s_arcache;
    wire [2:0] s_arprot;
    wire s_arvalid;
    reg s_arready;

    // Slave R
    reg [5:0] s_rid;
    reg [31:0] s_rdata;
    reg [1:0] s_rresp;
    reg s_rlast, s_rvalid;
    wire s_rready;

    integer errors;

    axi4_interconnect_3m dut (
        .clk(clk), .resetn(resetn),

        .m_awaddr(m_awaddr), .m_awid(m_awid),
        .m_awlen(m_awlen), .m_awsize(m_awsize),
        .m_awburst(m_awburst), .m_awlock(m_awlock),
        .m_awcache(m_awcache), .m_awprot(m_awprot),
        .m_awvalid(m_awvalid), .m_awready(m_awready),

        .m_wdata(m_wdata), .m_wstrb(m_wstrb),
        .m_wlast(m_wlast), .m_wvalid(m_wvalid),
        .m_wready(m_wready),

        .m_bid(m_bid), .m_bresp(m_bresp),
        .m_bvalid(m_bvalid), .m_bready(m_bready),

        .m_araddr(m_araddr), .m_arid(m_arid),
        .m_arlen(m_arlen), .m_arsize(m_arsize),
        .m_arburst(m_arburst), .m_arlock(m_arlock),
        .m_arcache(m_arcache), .m_arprot(m_arprot),
        .m_arvalid(m_arvalid), .m_arready(m_arready),

        .m_rid(m_rid), .m_rdata(m_rdata),
        .m_rresp(m_rresp), .m_rlast(m_rlast),
        .m_rvalid(m_rvalid), .m_rready(m_rready),

        .s_awaddr(s_awaddr), .s_awid(s_awid),
        .s_awlen(s_awlen), .s_awsize(s_awsize),
        .s_awburst(s_awburst), .s_awlock(s_awlock),
        .s_awcache(s_awcache), .s_awprot(s_awprot),
        .s_awvalid(s_awvalid), .s_awready(s_awready),

        .s_wdata(s_wdata), .s_wstrb(s_wstrb),
        .s_wlast(s_wlast), .s_wvalid(s_wvalid),
        .s_wready(s_wready),

        .s_bid(s_bid), .s_bresp(s_bresp),
        .s_bvalid(s_bvalid), .s_bready(s_bready),

        .s_araddr(s_araddr), .s_arid(s_arid),
        .s_arlen(s_arlen), .s_arsize(s_arsize),
        .s_arburst(s_arburst), .s_arlock(s_arlock),
        .s_arcache(s_arcache), .s_arprot(s_arprot),
        .s_arvalid(s_arvalid), .s_arready(s_arready),

        .s_rid(s_rid), .s_rdata(s_rdata),
        .s_rresp(s_rresp), .s_rlast(s_rlast),
        .s_rvalid(s_rvalid), .s_rready(s_rready)
    );

    always #5 clk = ~clk;

    // =====================================================
    // WRITE TEST: AW HANDSHAKE FOLLOWED BY W HANDSHAKE
    // =====================================================
    task write_test;
        input integer master;
        input [31:0] address;
        input [3:0] local_id;
        input [31:0] data;
        input [3:0] strobe;
        begin
            $display("\nWRITE TEST: M%0d", master);

            // Drive AW request
            @(negedge clk);
            m_awaddr[master*32 +: 32] = address;
            m_awid[master*4 +: 4] = local_id;
            m_awlen[master*8 +: 8] = 8'd0;
            m_awsize[master*2 +: 2] = 2'b10;
            m_awburst[master*2 +: 2] = 2'b01;
            m_awvalid = (3'b001 << master);
            s_awready = 1'b1;

            wait (s_awvalid === 1'b1);
            #1;

            if (s_awaddr !== address ||
                s_awid !== {master[1:0], local_id}) begin
                $display("FAIL: M%0d AW addr=%h ID=%h",
                         master, s_awaddr, s_awid);
                errors = errors + 1;
            end
            else
                $display("PASS: M%0d AW addr=%h ID=%h",
                         master, s_awaddr, s_awid);

            // Complete AW handshake
            @(posedge clk);
            #1;
            m_awvalid = 3'b000;
            s_awready = 1'b0;

            // Drive this master's write data
            @(negedge clk);
            m_wdata[master*32 +: 32] = data;
            m_wstrb[master*4 +: 4] = strobe;
            m_wlast[master] = 1'b1;
            m_wvalid = (3'b001 << master);
            s_wready = 1'b1;

            wait (s_wvalid === 1'b1);
            #1;

            if (s_wdata !== data ||
                s_wstrb !== strobe ||
                s_wlast !== 1'b1 ||
                m_wready !== (3'b001 << master)) begin
                $display("FAIL: M%0d W data=%h strb=%b ready=%b",
                         master, s_wdata, s_wstrb, m_wready);
                errors = errors + 1;
            end
            else
                $display("PASS: M%0d W data=%h strb=%b",
                         master, s_wdata, s_wstrb);

            // Complete final W beat
            @(posedge clk);
            #1;
            m_wvalid = 3'b000;
            s_wready = 1'b0;
            m_wlast[master] = 1'b0;

            // Wait for owner to return to idle
            @(negedge clk);
            #1;
            if (dut.w_busy !== 1'b0) begin
                $display("FAIL: W router did not return to idle");
                errors = errors + 1;
            end
            else
                $display("PASS: W router returned to idle");
        end
    endtask

    // =====================================================
    // WRITE RESPONSE ROUTING
    // =====================================================
    task b_test;
        input integer master;
        input [3:0] local_id;
        input [1:0] response;
        begin
            $display("\nB RESPONSE TEST: M%0d", master);

            @(negedge clk);
            s_bid = {master[1:0], local_id};
            s_bresp = response;
            s_bvalid = 1'b1;
            m_bready = (3'b001 << master);
            #1;

            if (m_bvalid !== (3'b001 << master) ||
                s_bready !== 1'b1 ||
                m_bid[master*4 +: 4] !== local_id ||
                m_bresp[master*2 +: 2] !== response) begin
                $display("FAIL: B response routing");
                errors = errors + 1;
            end
            else
                $display("PASS: B response routed to M%0d", master);

            @(negedge clk);
            s_bvalid = 1'b0;
            m_bready = 3'b000;
        end
    endtask

    // =====================================================
    // READ ADDRESS AND READ DATA ROUTING
    // =====================================================
    task read_test;
        input integer master;
        input [31:0] address;
        input [3:0] local_id;
        input [31:0] data;
        input [1:0] response;
        begin
            $display("\nREAD TEST: M%0d", master);

            // Read address
            @(negedge clk);
            m_araddr[master*32 +: 32] = address;
            m_arid[master*4 +: 4] = local_id;
            m_arlen[master*8 +: 8] = 8'd0;
            m_arsize[master*2 +: 2] = 2'b10;
            m_arburst[master*2 +: 2] = 2'b01;
            m_arvalid = (3'b001 << master);
            s_arready = 1'b1;

            wait (s_arvalid === 1'b1);
            #1;

            if (s_araddr !== address ||
                s_arid !== {master[1:0], local_id}) begin
                $display("FAIL: AR addr=%h ID=%h",
                         s_araddr, s_arid);
                errors = errors + 1;
            end
            else
                $display("PASS: AR addr=%h ID=%h",
                         s_araddr, s_arid);

            @(posedge clk);
            #1;
            m_arvalid = 3'b000;
            s_arready = 1'b0;

            // Return one read-data beat
            @(negedge clk);
            s_rid = {master[1:0], local_id};
            s_rdata = data;
            s_rresp = response;
            s_rlast = 1'b1;
            s_rvalid = 1'b1;
            m_rready = (3'b001 << master);
            #1;

            if (m_rvalid !== (3'b001 << master) ||
                s_rready !== 1'b1 ||
                m_rid[master*4 +: 4] !== local_id ||
                m_rdata[master*32 +: 32] !== data ||
                m_rresp[master*2 +: 2] !== response ||
                m_rlast[master] !== 1'b1) begin
                $display("FAIL: R response routing to M%0d", master);
                errors = errors + 1;
            end
            else
                $display("PASS: R data=%h routed to M%0d",
                         data, master);

            @(negedge clk);
            s_rvalid = 1'b0;
            s_rlast = 1'b0;
            m_rready = 3'b000;
        end
    endtask

    // =====================================================
    // MAIN TEST
    // =====================================================
    initial begin
        clk = 0;
        resetn = 0;
        errors = 0;

        m_awaddr = 0;
        m_awid = 0;
        m_awlen = 0;
        m_awsize = 0;
        m_awburst = 0;
        m_awlock = 0;
        m_awcache = 0;
        m_awprot = 0;
        m_awvalid = 0;

        m_wdata = 0;
        m_wstrb = 0;
        m_wlast = 0;
        m_wvalid = 0;

        m_bready = 0;

        m_araddr = 0;
        m_arid = 0;
        m_arlen = 0;
        m_arsize = 0;
        m_arburst = 0;
        m_arlock = 0;
        m_arcache = 0;
        m_arprot = 0;
        m_arvalid = 0;

        m_rready = 0;

        s_awready = 0;
        s_wready = 0;
        s_bid = 0;
        s_bresp = 0;
        s_bvalid = 0;
        s_arready = 0;
        s_rid = 0;
        s_rdata = 0;
        s_rresp = 0;
        s_rlast = 0;
        s_rvalid = 0;

        $display("======================================");
        $display(" 3-MASTER AXI4 INTERCONNECT TEST");
        $display("======================================");

        repeat (3) @(posedge clk);
        @(negedge clk);
        resetn = 1'b1;

        // Write transactions through each master
        write_test(0, 32'h00000020, 4'h3,
                   32'hAABBCCDD, 4'hF);
        write_test(1, 32'h00010010, 4'h5,
                   32'h12345678, 4'hC);
        write_test(2, 32'h00020040, 4'h9,
                   32'hDEADBEEF, 4'h3);

        // Write responses
        b_test(0, 4'h3, 2'b00);
        b_test(1, 4'h5, 2'b10);
        b_test(2, 4'h9, 2'b11);

        // Read transactions through each master
        read_test(0, 32'h00000004, 4'h1,
                  32'h11112222, 2'b00);
        read_test(1, 32'h00010008, 4'h2,
                  32'h33334444, 2'b10);
        read_test(2, 32'h0002000C, 4'h4,
                  32'h55556666, 2'b00);

        $display("\n======================================");
        if (errors == 0)
            $display("ALL INTERCONNECT TESTS PASSED");
        else
            $display("INTERCONNECT TEST FAILED: %0d errors", errors);
        $display("======================================");

        $finish;
    end

endmodule
