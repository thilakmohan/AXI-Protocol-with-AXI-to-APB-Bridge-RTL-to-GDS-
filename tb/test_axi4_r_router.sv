module test_axi4_r_router;

reg [5:0]  s_rid;
    reg [31:0] s_rdata;
    reg [1:0]  s_rresp;
    reg        s_rlast;
    reg        s_rvalid;

    wire s_rready;

    reg [2:0] m_rready;

wire [11:0] m_rid;
    wire [95:0] m_rdata;
    wire [5:0]  m_rresp;
    wire [2:0]  m_rlast;
    wire [2:0]  m_rvalid;

    integer errors;

axi4_r_router dut (
        .s_rid    (s_rid),
        .s_rdata  (s_rdata),
        .s_rresp  (s_rresp),
        .s_rlast  (s_rlast),
        .s_rvalid (s_rvalid),
        .s_rready (s_rready),

        .m_rready (m_rready),

.m_rid    (m_rid),
        .m_rdata  (m_rdata),
        .m_rresp  (m_rresp),
        .m_rlast  (m_rlast),
        .m_rvalid (m_rvalid)
    );

task check_response;
        input [5:0]  test_id;
        input [31:0] test_data;
        input [1:0]  test_resp;
        input        test_last;
        input        test_valid;
        input [2:0]  test_ready;

input [2:0]  expected_valid;
        input        expected_ready;

begin
            s_rid    = test_id;
            s_rdata  = test_data;
            s_rresp  = test_resp;
            s_rlast  = test_last;
            s_rvalid = test_valid;
            m_rready = test_ready;

            #1;

if ((m_rvalid !== expected_valid) ||
                (s_rready !== expected_ready)) begin

$display(
                    "FAIL: RID=%h RDATA=%h RVALID=%b RREADY=%b",
                    s_rid, s_rdata, m_rvalid, s_rready
                );

$display(
                    "Expected: RVALID=%b RREADY=%b",
                    expected_valid, expected_ready
                );

                errors = errors + 1;

end
            else begin

$display(
                    "PASS: RID=%h RDATA=%h RVALID=%b RREADY=%b",
                    s_rid, s_rdata, m_rvalid, s_rready
                );

            end

end
    endtask

    initial begin

errors   = 0;
        s_rid    = 6'b0;
        s_rdata  = 32'b0;
        s_rresp  = 2'b0;
        s_rlast  = 1'b0;
        s_rvalid = 1'b0;
        m_rready = 3'b0;

$display("================================");
        $display(" AXI4 R ROUTER TEST");
        $display("================================");

// TEST 1: Response routed to Master 0
        check_response(
            6'h03, 32'hAABBCCDD, 2'b00, 1'b1, 1'b1,
            3'b001, 3'b001, 1'b1
        );

if ((m_rid[3:0] !== 4'h3) ||
            (m_rdata[31:0] !== 32'hAABBCCDD) ||
            (m_rresp[1:0] !== 2'b00) ||
            (m_rlast[0] !== 1'b1)) begin

$display("FAIL: Master 0 response fields incorrect");
            errors = errors + 1;

end
        else begin
            $display("PASS: Master 0 response fields");
        end

// TEST 2: Response routed to Master 1
        check_response(
            6'h15, 32'h12345678, 2'b10, 1'b1, 1'b1,
            3'b010, 3'b010, 1'b1
        );

if ((m_rid[7:4] !== 4'h5) ||
            (m_rdata[63:32] !== 32'h12345678) ||
            (m_rresp[3:2] !== 2'b10) ||
            (m_rlast[1] !== 1'b1)) begin

$display("FAIL: Master 1 response fields incorrect");
            errors = errors + 1;

end
        else begin
            $display("PASS: Master 1 response fields");
        end

// TEST 3: Response routed to Master 2
        check_response(
            6'h29, 32'hDEADBEEF, 2'b00, 1'b1, 1'b1,
            3'b100, 3'b100, 1'b1
        );

if ((m_rid[11:8] !== 4'h9) ||
            (m_rdata[95:64] !== 32'hDEADBEEF) ||
            (m_rresp[5:4] !== 2'b00) ||
            (m_rlast[2] !== 1'b1)) begin

$display("FAIL: Master 2 response fields incorrect");
            errors = errors + 1;

end
        else begin
            $display("PASS: Master 2 response fields");
        end

// TEST 4: Backpressure from Master 1
        check_response(
            6'h17, 32'hCAFEBABE, 2'b00, 1'b0, 1'b1,
            3'b000, 3'b010, 1'b0
        );

// TEST 5: No valid response
        check_response(
            6'h03, 32'h00000000, 2'b00, 1'b0, 1'b0,
            3'b111, 3'b000, 1'b1
        );

// TEST 6: Reserved master tag 11
        check_response(
            6'h30, 32'hFFFFFFFF, 2'b00, 1'b1, 1'b1,
            3'b111, 3'b000, 1'b0
        );

        $display("--------------------------------");

if (errors == 0)
            $display("ALL R ROUTER TESTS PASSED");
        else
            $display("R ROUTER TEST FAILED: %0d errors", errors);

        $finish;

    end

endmodule