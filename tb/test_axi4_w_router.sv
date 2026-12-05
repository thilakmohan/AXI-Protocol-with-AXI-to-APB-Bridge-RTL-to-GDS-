module test_axi4_w_router;

    reg clk;
    reg resetn;

    reg aw_accept;
    reg [2:0] aw_owner;

    reg [95:0] m_wdata;
    reg [11:0] m_wstrb;
    reg [2:0]  m_wlast;
    reg [2:0]  m_wvalid;
    wire [2:0] m_wready;

    wire [31:0] s_wdata;
    wire [3:0]  s_wstrb;
    wire        s_wlast;
    wire        s_wvalid;
    reg         s_wready;

    integer errors;

    axi4_w_router dut (
        .clk        (clk),
        .resetn     (resetn),
        .aw_accept  (aw_accept),
        .aw_owner   (aw_owner),
        .m_wdata    (m_wdata),
        .m_wstrb    (m_wstrb),
        .m_wlast    (m_wlast),
        .m_wvalid   (m_wvalid),
        .m_wready   (m_wready),
        .s_wdata    (s_wdata),
        .s_wstrb    (s_wstrb),
        .s_wlast    (s_wlast),
        .s_wvalid   (s_wvalid),
        .s_wready   (s_wready)
    );

    // 100 MHz clock
    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_data;
        input [31:0] expected_data;
        input [3:0]  expected_strb;
        input [2:0]  expected_owner_ready;

        begin
            #1;

            if ((s_wdata !== expected_data) ||
                (s_wstrb !== expected_strb) ||
                (s_wvalid !== 1'b1) ||
                (m_wready !== expected_owner_ready)) begin

                $display(
                    "FAIL: data=%h strb=%b valid=%b ready=%b",
                    s_wdata, s_wstrb, s_wvalid, m_wready
                );

                $display(
                    "Expected: data=%h strb=%b ready=%b",
                    expected_data, expected_strb,
                    expected_owner_ready
                );

                errors = errors + 1;
            end
            else begin
                $display(
                    "PASS: data=%h strb=%b valid=%b ready=%b",
                    s_wdata, s_wstrb, s_wvalid, m_wready
                );
            end
        end
    endtask

    task send_burst;
        input [2:0]  selected_owner;
        input [31:0] data_value;
        input [3:0]  strobe_value;

        begin
            // Prepare selected master's write data.
            @(negedge clk);

            case (selected_owner)

                3'b001: begin
                    m_wdata[31:0] = data_value;
                    m_wstrb[3:0]  = strobe_value;
                    m_wlast[0]    = 1'b1;
                    m_wvalid[0]   = 1'b1;
                end

                3'b010: begin
                    m_wdata[63:32] = data_value;
                    m_wstrb[7:4]   = strobe_value;
                    m_wlast[1]     = 1'b1;
                    m_wvalid[1]    = 1'b1;
                end

                3'b100: begin
                    m_wdata[95:64] = data_value;
                    m_wstrb[11:8]  = strobe_value;
                    m_wlast[2]     = 1'b1;
                    m_wvalid[2]    = 1'b1;
                end

            endcase

            // Simulate acceptance of the AW transaction.
            aw_owner  = selected_owner;
            aw_accept = 1'b1;

            @(negedge clk);
            aw_accept = 1'b0;

            // TEST: Downstream backpressure.
            s_wready = 1'b0;

            check_data(data_value, strobe_value, 3'b000);

            // Allow downstream acceptance.
            @(negedge clk);
            s_wready = 1'b1;

            check_data(data_value, strobe_value, selected_owner);

            if (s_wlast !== 1'b1) begin
                $display("FAIL: WLAST should be asserted");
                errors = errors + 1;
            end
            else begin
                $display("PASS: WLAST asserted");
            end

            // Complete WVALID && WREADY.
            @(posedge clk);
            #1;

            @(negedge clk);
            s_wready = 1'b0;
            m_wvalid = 3'b000;
            m_wlast  = 3'b000;

            #1;

            if ((s_wvalid !== 1'b0) ||
                (m_wready !== 3'b000)) begin

                $display("FAIL: W channel did not return to idle");
                errors = errors + 1;
            end
            else begin
                $display("PASS: W channel returned to idle");
            end
        end
    endtask

    initial begin
        errors     = 0;
        resetn     = 1'b0;
        aw_accept  = 1'b0;
        aw_owner   = 3'b000;
        m_wdata    = 96'b0;
        m_wstrb    = 12'b0;
        m_wlast    = 3'b0;
        m_wvalid   = 3'b000;
        s_wready   = 1'b0;

        $display("================================");
        $display(" AXI4 W ROUTER TEST");
        $display("================================");

        repeat (2) @(negedge clk);
        resetn = 1'b1;

        // TEST 1: Master 0
        send_burst(3'b001, 32'hAABBCCDD, 4'b1111);

        // TEST 2: Master 1
        send_burst(3'b010, 32'h12345678, 4'b1100);

        // TEST 3: Master 2
        send_burst(3'b100, 32'hDEADBEEF, 4'b0011);

        $display("--------------------------------");

        if (errors == 0)
            $display("ALL W ROUTER TESTS PASSED");
        else
            $display("W ROUTER TEST FAILED: %0d errors", errors);

        $finish;
    end

    // Timeout protection
    initial begin
        #2000;
        $display("ERROR: Testbench timeout");
        $finish;
    end

endmodule
