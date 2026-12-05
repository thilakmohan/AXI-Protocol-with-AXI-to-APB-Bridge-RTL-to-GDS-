`timescale 1ns/1ps

module test_axi4_b_router;

reg  [5:0]  s_bid;
    reg  [1:0]  s_bresp;
    reg         s_bvalid;
    wire        s_bready;

    reg  [2:0]  m_bready;

wire [11:0] m_bid;
    wire [5:0]  m_bresp;
    wire [2:0]  m_bvalid;

    integer errors;

axi4_b_router dut (
        .s_bid(s_bid),
        .s_bresp(s_bresp),
        .s_bvalid(s_bvalid),
        .s_bready(s_bready),
        .m_bready(m_bready),
        .m_bid(m_bid),
        .m_bresp(m_bresp),
        .m_bvalid(m_bvalid)
    );

task check_result;
        input [8*60-1:0] test_name;
        input expected_ready;
        input [2:0] expected_valid;
        begin
            #1;
            if ((s_bready !== expected_ready) ||
                (m_bvalid !== expected_valid)) begin
                $display("FAIL: %0s", test_name);
                $display("  s_bready: expected=%b actual=%b",
                         expected_ready, s_bready);
                $display("  m_bvalid: expected=%b actual=%b",
                         expected_valid, m_bvalid);
                errors = errors + 1;
            end
            else begin
                $display("PASS: %0s", test_name);
            end
        end
    endtask

initial begin
        errors    = 0;
        s_bid     = 6'b0;
        s_bresp   = 2'b0;
        s_bvalid  = 1'b0;
        m_bready  = 3'b000;

$display("================================");
        $display(" AXI4 B CHANNEL ROUTER TEST");
        $display("================================");

// Test 1: Response to Master 0
        s_bid    = 6'h03;
        s_bresp  = 2'b00; // OKAY
        s_bvalid = 1'b1;
        m_bready = 3'b001;
        check_result("Master 0 response", 1'b1, 3'b001);

if ((m_bid[3:0] !== 4'h3) ||
            (m_bresp[1:0] !== 2'b00)) begin
            $display("FAIL: Master 0 BID/BRESP incorrect");
            errors = errors + 1;
        end

// Test 2: Response to Master 1
        s_bid    = 6'h15;
        s_bresp  = 2'b10; // SLVERR
        s_bvalid = 1'b1;
        m_bready = 3'b010;
        check_result("Master 1 response", 1'b1, 3'b010);

if ((m_bid[7:4] !== 4'h5) ||
            (m_bresp[3:2] !== 2'b10)) begin
            $display("FAIL: Master 1 BID/BRESP incorrect");
            errors = errors + 1;
        end

// Test 3: Response to Master 2
        s_bid    = 6'h29;
        s_bresp  = 2'b11; // DECERR
        s_bvalid = 1'b1;
        m_bready = 3'b100;
        check_result("Master 2 response", 1'b1, 3'b100);

if ((m_bid[11:8] !== 4'h9) ||
            (m_bresp[5:4] !== 2'b11)) begin
            $display("FAIL: Master 2 BID/BRESP incorrect");
            errors = errors + 1;
        end

// Test 4: Master 1 applies backpressure
        s_bid    = 6'h15;
        s_bresp  = 2'b00;
        s_bvalid = 1'b1;
        m_bready = 3'b001;
        check_result("Master 1 backpressure", 1'b0, 3'b010);

// Test 5: No valid response
        s_bid    = 6'h03;
        s_bresp  = 2'b00;
        s_bvalid = 1'b0;
        m_bready = 3'b001;
        check_result("No valid response", 1'b1, 3'b000);

// Test 6: Reserved master tag 11
        s_bid    = 6'h30;
        s_bresp  = 2'b00;
        s_bvalid = 1'b1;
        m_bready = 3'b111;
        check_result("Reserved ID tag", 1'b0, 3'b000);

if (errors == 0)
            $display("B ROUTER TEST PASSED");
        else
            $display("B ROUTER TEST FAILED: %0d errors", errors);

$finish;
    end

endmodule