"! <p class="shorttext synchronized">ABAP Unit Tests: Test Scenarios</p>
"! <p><strong>Usage:</strong>
"! <ol>
"! <li>Local class LCL_AUNIT_TEST_CASES in class under test:</li>
"!  <ol><li>Create a local class LCL_AUNIT_TEST_CASES inheriting from {@link ZIAL_CL_AUNIT_TEST_CASES}
"!          as local type in the class you want to test wih AUNIT</li>
"!      <li>Add the custom input and expected value structures as type definitions to PUBLIC SECTION</li>
"!      <li>Redefine methods {@link ZIAL_CL_AUNIT_TEST_CASES.METH:INIT_STRUCT_INPUT} and
"!          {@link ZIAL_CL_AUNIT_TEST_CASES.METH:INIT_STRUCT_EXPECTED}</li>
"!  </ol>
"! <li>Test class in class under test:</li>
"!  <ol><li>Add parameter T_TEST_CASES of type ZIAL_TT_AUNIT_TEST_CASE_MAINT to structure S_TDC_DATA</li>
"!      <li>Supply IO_TEST_CASES = NEW LCL_AUNIT_TEST_CASES( REF #( MS_TDC_DATA-T_TEST_CASES )
"!          to ZIAL_CL_AUNIT=>ON_CLASS_SETUP</li>
"!      <li>Use method MO_AUNIT->DET_TEST_CASE to determine the test case-specific INPUT and EXPECTED values</li>
"!  </ol>
"! <li>SECATT:</li>
"!  <ol><li>Create a test data container for the AUNIT test class</li>
"!      <li>Add parameter T_TEST_CASES of type ZIAL_TT_AUNIT_TEST_CASE_MAINT</li>
"!      <li>Add values to parameter T_TEST_CASES whereas TEST_ID is the test method name and refer to them as
"!          ATTRIBUTE the following format:</li>
"!      <ul><li>Elements: 'ELEMENT', e.g. 'EXPECTED-PARAM1'</li>
"!          <li>Structure: 'STRUCT-', e.g. 'INPUT-S_TEST-PARAM1'</li>
"!          <li>Table: 'TABLE[INDEX]-', e.g. 'INPUT-T_R_MATNR[1]-SIGN'</li>
"!      </ul>
"!  </ol>
"! </ol>For examples see where-used list or implementation of test class of {@link ZIAL_CL_AUNIT}</p>
CLASS zial_cl_aunit_test_cases DEFINITION
  PUBLIC ABSTRACT
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS constructor
      IMPORTING ir_tdc_test_cases TYPE REF TO zial_tt_aunit_test_case_maint.

    METHODS deserialize
      RAISING zcx_error.

    METHODS det_test_case
      EXPORTING VALUE(ev_test_id)  TYPE string
                VALUE(es_input)    TYPE any
                VALUE(es_expected) TYPE any.

  PROTECTED SECTION.
    TYPES: BEGIN OF s_path_part,
             component TYPE string,
             tab_index TYPE i,
           END OF s_path_part,
           t_path_parts TYPE STANDARD TABLE OF s_path_part WITH EMPTY KEY.

    DATA mr_tdc_test_cases TYPE REF TO zial_tt_aunit_test_case_maint.
    DATA mt_test_cases     TYPE zial_tt_aunit_test_case.

    METHODS parse_path
      IMPORTING iv_path         TYPE string
      RETURNING VALUE(rt_parts) TYPE t_path_parts
      RAISING   zcx_error.

    METHODS assign_path
      IMPORTING iv_level     TYPE i
                iv_value     TYPE string
                iv_path      TYPE string
                it_parts     TYPE t_path_parts
      CHANGING  cr_component TYPE REF TO data
      RAISING   zcx_error.

    METHODS assign_element
      IMPORTING iv_value     TYPE string
      CHANGING  cr_component TYPE REF TO data
      RAISING   zcx_error.

    METHODS init_struct_input ABSTRACT
      RETURNING VALUE(rr_input) TYPE REF TO data.

    METHODS init_struct_expected ABSTRACT
      RETURNING VALUE(rr_expected) TYPE REF TO data.

ENDCLASS.


CLASS zial_cl_aunit_test_cases IMPLEMENTATION.

  METHOD constructor.

    mr_tdc_test_cases = ir_tdc_test_cases.

  ENDMETHOD.


  METHOD deserialize.

    DATA lr_next TYPE REF TO data.

    IF    mr_tdc_test_cases    IS NOT BOUND
       OR mr_tdc_test_cases->* IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT mr_tdc_test_cases->* ASSIGNING FIELD-SYMBOL(<ls_tdc_test_case>).

      ASSIGN mt_test_cases[ test_id = <ls_tdc_test_case>-test_id ] TO FIELD-SYMBOL(<ls_test_case>) ELSE UNASSIGN.
      IF <ls_test_case> IS NOT ASSIGNED.
        INSERT VALUE #( test_id  = <ls_tdc_test_case>-test_id
                        input    = init_struct_input( )
                        expected = init_struct_expected( ) ) INTO TABLE mt_test_cases ASSIGNING <ls_test_case>.
      ENDIF.

      GET REFERENCE OF <ls_test_case> INTO lr_next.

      DATA(lt_parts) = parse_path( <ls_tdc_test_case>-attribute ).
      assign_path( EXPORTING it_parts     = lt_parts
                             iv_level     = 1
                             iv_value     = <ls_tdc_test_case>-value
                             iv_path      = <ls_tdc_test_case>-attribute
                   CHANGING  cr_component = lr_next ).

    ENDLOOP.

  ENDMETHOD.


  METHOD parse_path.

    DATA lt_segments TYPE STANDARD TABLE OF string WITH EMPTY KEY.

    SPLIT iv_path AT '-' INTO TABLE lt_segments.

    IF lt_segments IS INITIAL.
      RETURN.
    ENDIF.

    LOOP AT lt_segments ASSIGNING FIELD-SYMBOL(<lv_segment>).

      DATA(ls_part) = VALUE s_path_part( ).

      FIND FIRST OCCURRENCE OF '[' IN <lv_segment> MATCH OFFSET DATA(lv_offset).
      IF sy-subrc EQ 0.

        ls_part-component = <lv_segment>(lv_offset).

        DATA(lv_tmp_index) = lv_offset + 1.
        DATA(lv_index) = <lv_segment>+lv_tmp_index.

        FIND FIRST OCCURRENCE OF ']' IN lv_index MATCH OFFSET DATA(lv_length).
        IF    sy-subrc  NE 0
           OR lv_length EQ 0.
          RAISE EXCEPTION TYPE zcx_error
                MESSAGE e001.
        ENDIF.

        TRY.
            ls_part-tab_index = CONV #( lv_index(lv_length) ).

          CATCH cx_sy_conversion_no_number.
            RAISE EXCEPTION TYPE zcx_error
                  MESSAGE e002.

        ENDTRY.

        IF ls_part-tab_index LE 0.
          RAISE EXCEPTION TYPE zcx_error
                MESSAGE e003.
        ENDIF.

      ELSE.

        ls_part-component = <lv_segment>.

      ENDIF.

      IF ls_part-component IS INITIAL.
        RAISE EXCEPTION TYPE zcx_error
              MESSAGE e004.
      ENDIF.

      INSERT ls_part INTO TABLE rt_parts.

    ENDLOOP.

  ENDMETHOD.


  METHOD assign_path.

    DATA lr_next_component TYPE REF TO data.

    FIELD-SYMBOLS <ls_structure>  TYPE any.
    FIELD-SYMBOLS <lt_table>      TYPE INDEX TABLE.
    FIELD-SYMBOLS <lv_table_line> TYPE any.

    IF iv_level GT lines( it_parts ).
      RETURN.
    ENDIF.

    IF cr_component IS NOT BOUND.
      RAISE EXCEPTION TYPE zcx_error
            MESSAGE e005.
    ENDIF.

    DATA(ls_part) = it_parts[ iv_level ].

    DATA(lo_type_descr) = cl_abap_typedescr=>describe_by_data_ref( cr_component ).
    CASE lo_type_descr->kind.
      WHEN cl_abap_typedescr=>kind_struct.
        ASSIGN cr_component->* TO <ls_structure>.

        ASSIGN COMPONENT ls_part-component OF STRUCTURE <ls_structure> TO FIELD-SYMBOL(<lx_component>).
        IF sy-subrc NE 0.
          RAISE EXCEPTION TYPE zcx_error
                MESSAGE e006.
        ENDIF.

        GET REFERENCE OF <lx_component> INTO lr_next_component.

        IF ls_part-tab_index GT 0.

          assign_path( EXPORTING it_parts     = it_parts
                                 iv_level     = iv_level
                                 iv_value     = iv_value
                                 iv_path      = iv_path
                       CHANGING  cr_component = lr_next_component ).

        ELSE.

          IF iv_level EQ lines( it_parts ).
            assign_element( EXPORTING iv_value     = iv_value
                            CHANGING  cr_component = lr_next_component ).
          ELSE.
            assign_path( EXPORTING it_parts     = it_parts
                                   iv_level     = iv_level + 1
                                   iv_value     = iv_value
                                   iv_path      = iv_path
                         CHANGING  cr_component = lr_next_component ).
          ENDIF.

        ENDIF.

      WHEN cl_abap_typedescr=>kind_table.
        DATA(lo_table_descr) = CAST cl_abap_tabledescr( lo_type_descr ).
        IF lo_table_descr->table_kind NE cl_abap_tabledescr=>tablekind_std.
          RAISE EXCEPTION TYPE zcx_error
                MESSAGE e007.
        ENDIF.

        ASSIGN cr_component->* TO <lt_table>.

        WHILE lines( <lt_table> ) LT ls_part-tab_index.
          INSERT INITIAL LINE INTO TABLE <lt_table>.
        ENDWHILE.

        ASSIGN <lt_table>[ ls_part-tab_index ] TO <lv_table_line>.
        IF sy-subrc NE 0.
          RAISE EXCEPTION TYPE zcx_error
                MESSAGE e008.
        ENDIF.

        GET REFERENCE OF <lv_table_line> INTO lr_next_component.
        assign_path( EXPORTING it_parts     = it_parts
                               iv_level     = iv_level + 1
                               iv_value     = iv_value
                               iv_path      = iv_path
                     CHANGING  cr_component = lr_next_component ).

      WHEN cl_abap_typedescr=>kind_ref.
        assign_path( EXPORTING it_parts     = it_parts
                               iv_level     = iv_level
                               iv_value     = iv_value
                               iv_path      = iv_path
                     CHANGING  cr_component = cr_component->* ).

      WHEN OTHERS.
        RAISE EXCEPTION TYPE zcx_error
              MESSAGE e009.

    ENDCASE.

  ENDMETHOD.


  METHOD assign_element.

    FIELD-SYMBOLS <lv_component> TYPE any.

    DATA(lo_type) = cl_abap_typedescr=>describe_by_data_ref( cr_component ).
    IF lo_type->kind NE cl_abap_typedescr=>kind_elem.
      RAISE EXCEPTION TYPE zcx_error
            MESSAGE e010.
    ENDIF.

    ASSIGN cr_component->* TO <lv_component> ELSE UNASSIGN.
    IF <lv_component> IS NOT ASSIGNED.
      RAISE EXCEPTION TYPE zcx_error
            MESSAGE e009.
    ENDIF.

    <lv_component> = iv_value.

  ENDMETHOD.


  METHOD det_test_case.

    DATA(lt_callstack) = VALUE sys_callst( ).
    CALL FUNCTION 'SYSTEM_CALLSTACK'
      IMPORTING et_callstack = lt_callstack.
    DELETE lt_callstack WHERE progname CS 'AUNIT'.

    ev_test_id = VALUE #( lt_callstack[ 1 ]-eventname OPTIONAL ).
    IF ev_test_id IS INITIAL.
      RETURN.
    ENDIF.

    ASSIGN mt_test_cases[ test_id = ev_test_id ] TO FIELD-SYMBOL(<ls_test_case>).
    IF <ls_test_case> IS NOT ASSIGNED.
      RETURN.
    ENDIF.

    es_input    = <ls_test_case>-input->*.
    es_expected = <ls_test_case>-expected->*.

  ENDMETHOD.

ENDCLASS.
