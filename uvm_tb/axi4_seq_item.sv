`ifndef AXI4_SEQ_ITEM_SV
`define AXI4_SEQ_ITEM_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class axi4_seq_item extends uvm_sequence_item;

    int unsigned master_id;
    bit          is_write;
    logic [31:0] addr;
    logic [3:0]  id;
    logic [7:0]  len;
    logic [2:0]  size;
    logic [1:0]  burst;

    logic [31:0] wdata[];
    logic [3:0]  wstrb[];

    // Stimulus timing knobs
    int unsigned aw_w_order;   // 0: simultaneous, 1: AW first, 2: W first
    int unsigned bready_delay; // cycles before asserting BREADY
    int unsigned rready_delay; // cycles before asserting RREADY

    // Observed response fields
    logic [3:0]  bid;
    logic [1:0]  bresp;
    logic [3:0]  rid;
    logic [31:0] rdata[];
    logic [1:0]  rresp[];
    logic        rlast[];

    `uvm_object_utils_begin(axi4_seq_item)
        `uvm_field_int(master_id,    UVM_ALL_ON)
        `uvm_field_int(is_write,     UVM_ALL_ON)
        `uvm_field_int(addr,         UVM_ALL_ON)
        `uvm_field_int(id,           UVM_ALL_ON)
        `uvm_field_int(len,          UVM_ALL_ON)
        `uvm_field_int(size,         UVM_ALL_ON)
        `uvm_field_int(burst,        UVM_ALL_ON)
        `uvm_field_int(bresp,        UVM_ALL_ON)
        `uvm_field_int(bid,          UVM_ALL_ON)
        `uvm_field_int(rid,          UVM_ALL_ON)
    `uvm_object_utils_end

    function new(string name = "axi4_seq_item");
        super.new(name);
        size  = 3'b010;
        burst = 2'b01;
        len   = 8'd0;
    endfunction

    function void alloc_beats(int unsigned n);
        wdata = new[n];
        wstrb = new[n];
    endfunction

endclass

`endif
