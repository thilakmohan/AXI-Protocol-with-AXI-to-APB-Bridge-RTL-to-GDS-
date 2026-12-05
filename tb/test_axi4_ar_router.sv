`timescale 1ns/1ps

module test_axi4_ar_router;

    reg clk;
    reg resetn;
    reg [95:0] m_araddr;
    reg [11:0] m_arid;
    reg [23:0] m_arlen;
    reg [5:0]  m_arsize;
    reg [5:0]  m_arburst;
    reg [2:0]  m_arlock;
    reg [11:0] m_arcache;
    reg [8:0]  m_arprot;
    reg [2:0]  m_arvalid;

    wire [2:0] m_arready;

wire [31:0] s_araddr;
    wire [5:0]  s_arid;
    wire [7:0]  s_arlen;
    wire [1:0]  s_arsize;
    wire [1:0]  s_arburst;
    wire        s_arlock;
    wire [3:0]  s_arcache;
    wire [2:0]  s_arprot;
    wire        s_arvalid;

    reg s_arready;

    integer errors;

axi4_ar_router dut (
        .clk        (clk),
        .resetn     (resetn),

.m_araddr   (m_araddr),
        .m_arid     (m_arid),
        .m_arlen    (m_arlen),
        .m_arsize   (m_arsize),
        .m_arburst  (m_arburst),
        .m_arlock   (m_arlock),
        .m_arcache  (m_arcache),
        .m_arprot   (m_arprot),
        .m_arvalid  (m_arvalid),
        .m_arready  (m_arready),

.s_araddr   (s_araddr),
        .s_arid     (s_arid),
        .s_arlen    (s_arlen),
        .s_arsize   (s_arsize),
        .s_arburst  (s_arburst),
        .s_arlock   (s_arlock),
        .s_arcache  (s_arcache),
        .s_arprot   (s_arprot),
        .s_arvalid  (s_arvalid),
        .s_arready  (s_arready)
    );

// 100 MHz clock
    initial clk = 1'b0;
    always #5 clk = ~clk;

task check_ar;
        input [31:0] expected_addr;
        input [5:0]  expected_id;
        input [2:0]  expected_ready;

begin
            #1;

if ((s_araddr !== expected_addr) ||
                (s_arid !== expected_id) ||
                (m_arready !== expected_ready) ||
                (s_arvalid !== 1'b1)) begin

$display(
                    "FAIL: addr=%h id=%h valid=%b ready=%b",
                    s_araddr, s_arid, s_arvalid, m_arready
                );

$display(
                    "Expected: addr=%h id=%h ready=%b",
                    expected_addr, expected_id, expected_ready
                );

errors = errors + 1;
            end
            else begin
                $display(
                    "PASS: addr=%h id=%h valid=%b ready=%b",
                    s_araddr, s_arid, s_arvalid, m_arready
                );
            end
        end
    endtask

task send_ar;
        input [2:0]  master_valid;
        input [31:0] expected_addr;
        input [5:0]  expected_id;
        input [2:0]  expected_ready;

begin
            @(negedge clk);
            m_arvalid = master_valid;

// Wait for the arbiter to capture the request.
            @(posedge clk);
            #1;

// Check routing before acceptance.
            check_ar(expected_addr, expected_id, 3'b000);

// Assert downstream READY.
            @(negedge clk);
            s_arready = 1'b1;

            #1;

if (m_arready !== expected_ready) begin
                $display(
                    "FAIL: expected ready=%b got=%b",
                    expected_ready, m_arready
                );
                errors = errors + 1;
            end
            else begin
                $display("PASS: master ready=%b", m_arready);
            end

// Complete the AR handshake.
            @(posedge clk);
            #1;

@(negedge clk);
            m_arvalid = 3'b000;
            s_arready = 1'b0;
        end
    endtask

initial begin
        errors     = 0;
        resetn     = 1'b0;

m_araddr   = 96'b0;
        m_arid     = 12'b0;
        m_arlen    = 24'b0;
        m_arsize   = 6'b0;
        m_arburst  = 6'b0;
        m_arlock   = 3'b0;
        m_arcache  = 12'b0;
        m_arprot   = 9'b0;
        m_arvalid  = 3'b000;
        s_arready  = 1'b0;

$display("================================");
        $display(" AXI4 AR ROUTER TEST");
        $display("================================");

repeat (2) @(negedge clk);
        resetn = 1'b1;

// TEST 1: Master 0
        m_araddr[31:0] = 32'h00000020;
        m_arid[3:0]    = 4'h3;
        m_arlen[7:0]   = 8'd0;
        m_arsize[1:0]  = 2'd2;
        m_arburst[1:0] = 2'b01;

send_ar(
            3'b001,
            32'h00000020,
            6'h03,
            3'b001
        );

// TEST 2: Master 1
        m_araddr[63:32] = 32'h00010010;
        m_arid[7:4]     = 4'h5;
        m_arlen[15:8]   = 8'd0;
        m_arsize[3:2]   = 2'd2;
        m_arburst[3:2]  = 2'b01;

send_ar(
            3'b010,
            32'h00010010,
            6'h15,
            3'b010
        );

// TEST 3: Master 2
        m_araddr[95:64] = 32'h00020040;
        m_arid[11:8]    = 4'h9;
        m_arlen[23:16]  = 8'd0;
        m_arsize[5:4]   = 2'd2;
        m_arburst[5:4]  = 2'b01;

send_ar(
            3'b100,
            32'h00020040,
            6'h29,
            3'b100
        );

        $display("--------------------------------");

if (errors == 0)
            $display("ALL AR ROUTER TESTS PASSED");
        else
            $display("AR ROUTER TEST FAILED: %0d errors", errors);

$finish;
    end

initial begin
        #2000;
        $display("ERROR: Testbench timeout");
        $finish;
    end

endmodule