"! <p class="shorttext synchronized">ABAP Unit Test: Template</p>
CLASS ltc_aunit DEFINITION FINAL
  CREATE PUBLIC
  FOR TESTING RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    TYPES t_dummy TYPE STANDARD TABLE OF dummy WITH EMPTY KEY.

    TYPES: BEGIN OF s_tdc_data,
             t_dummy      TYPE t_dummy,
             t_test_cases TYPE zial_tt_aunit_test_case_maint,
           END OF s_tdc_data.

    CONSTANTS mc_tdc_cnt TYPE etobj_name VALUE 'ZIAL_TDC_AUNIT'.

    CLASS-DATA mo_aunit              TYPE REF TO zial_cl_aunit.
    CLASS-DATA ms_tdc_data           TYPE s_tdc_data.

    CLASS-DATA ms_test_case_input    TYPE lcl_aunit_test_cases=>s_input.
    CLASS-DATA ms_test_case_expected TYPE lcl_aunit_test_cases=>s_expected.

    CLASS-METHODS class_setup
      RAISING zcx_error.

    CLASS-METHODS class_teardown.

    METHODS setup.
    METHODS teardown.

    METHODS t0001 FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltc_aunit IMPLEMENTATION.

  METHOD class_setup.

    mo_aunit = zial_cl_aunit=>on_class_setup( iv_tdc_cnt    = mc_tdc_cnt
                                              ir_tdc_data   = REF #( ms_tdc_data )
                                              it_sql_data   = VALUE #( ##TODO " Example: Remove if not existing!
                                                                       ( tbl_name = 'ZIAL_T_DUMMY'
                                              tbl_data      = REF #( ms_tdc_data-t_dummy ) ) )
                                              io_test_cases = NEW lcl_aunit_test_cases( REF #( ms_tdc_data-t_test_cases ) ) ).

  ENDMETHOD.


  METHOD setup.

    mo_aunit->on_setup( ).

  ENDMETHOD.


  METHOD teardown.

    mo_aunit->on_teardown( ).

  ENDMETHOD.


  METHOD class_teardown.

    mo_aunit->on_class_teardown( ).

  ENDMETHOD.


  METHOD t0001.

    CHECK mo_aunit->is_active( abap_true ).

    mo_aunit->det_test_case( IMPORTING es_input    = ms_test_case_input
                                       es_expected = ms_test_case_expected ).

    ##TODO. " Test method of class under test
    DATA(lv_actual_result) = ms_test_case_input-dummy + 1.
    cl_abap_unit_assert=>assert_equals( exp = ms_test_case_expected-dummy
                                        act = lv_actual_result ).

  ENDMETHOD.

ENDCLASS.
