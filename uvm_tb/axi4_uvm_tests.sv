`ifndef AXI4_UVM_TESTS_SV
`define AXI4_UVM_TESTS_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class axi4_base_test extends uvm_test;
    `uvm_component_utils(axi4_base_test)

    axi4_env env;

    function new(string name = "axi4_base_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = axi4_env::type_id::create("env", this);
    endfunction
endclass

class axi4_regression_test extends axi4_base_test;
    `uvm_component_utils(axi4_regression_test)

    function new(string name = "axi4_regression_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    task run_phase(uvm_phase phase);
        axi4_directed_all_slaves_seq dir_seq;
        axi4_burst_seq               burst_seq;
        axi4_error_seq               err_seq;
        axi4_rand_rw_seq             rand_m0, rand_m1, rand_m2;
        axi4_rand_rw_seq             stress_seq;

        phase.raise_objection(this);

        // Phase 1: Directed all-6-slaves across M0, M1, M2
        dir_seq = axi4_directed_all_slaves_seq::type_id::create("dir_m0");
        dir_seq.start(env.m0_agent.sqr);
        dir_seq = axi4_directed_all_slaves_seq::type_id::create("dir_m1");
        dir_seq.start(env.m1_agent.sqr);
        dir_seq = axi4_directed_all_slaves_seq::type_id::create("dir_m2");
        dir_seq.start(env.m2_agent.sqr);

        // Phase 2: Multi-beat INCR & FIXED bursts on M1 and M2
        burst_seq = axi4_burst_seq::type_id::create("burst_m1");
        burst_seq.start(env.m1_agent.sqr);
        burst_seq = axi4_burst_seq::type_id::create("burst_m2");
        burst_seq.start(env.m2_agent.sqr);

        // Phase 3: Error & PSLVERR injection across all 6 slaves
        err_seq = axi4_error_seq::type_id::create("err_m0");
        err_seq.start(env.m0_agent.sqr);

        // Phase 4: Parallel 3-master contention (50 txns per master = 150 concurrent txns)
        rand_m0 = axi4_rand_rw_seq::type_id::create("rand_m0");
        rand_m1 = axi4_rand_rw_seq::type_id::create("rand_m1");
        rand_m2 = axi4_rand_rw_seq::type_id::create("rand_m2");
        rand_m0.num_txns = 50;
        rand_m1.num_txns = 50;
        rand_m2.num_txns = 50;

        fork
            rand_m0.start(env.m0_agent.sqr);
            rand_m1.start(env.m1_agent.sqr);
            rand_m2.start(env.m2_agent.sqr);
        join

        // Phase 5: Extra sequential random stress (100 more txns)
        stress_seq = axi4_rand_rw_seq::type_id::create("stress_m0");
        stress_seq.num_txns = 40;
        stress_seq.start(env.m0_agent.sqr);

        stress_seq = axi4_rand_rw_seq::type_id::create("stress_m1");
        stress_seq.num_txns = 30;
        stress_seq.start(env.m1_agent.sqr);

        stress_seq = axi4_rand_rw_seq::type_id::create("stress_m2");
        stress_seq.num_txns = 30;
        stress_seq.start(env.m2_agent.sqr);

        #200;
        phase.drop_objection(this);
    endtask
endclass

`endif
