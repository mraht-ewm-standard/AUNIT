CLASS lcl_aunit_test_cases DEFINITION
  INHERITING FROM zial_cl_aunit_test_cases.

  PUBLIC SECTION.
    TYPES: BEGIN OF s_input,
             dummy TYPE i,
           END OF s_input.
    TYPES: BEGIN OF s_expected,
             dummy TYPE i,
           END OF s_expected.

  PROTECTED SECTION.
    METHODS init_struct_input    REDEFINITION.
    METHODS init_struct_expected REDEFINITION.

ENDCLASS.


CLASS lcl_aunit_test_cases IMPLEMENTATION.

  METHOD init_struct_expected.

    CREATE DATA rr_expected TYPE s_expected.

  ENDMETHOD.


  METHOD init_struct_input.

    CREATE DATA rr_input TYPE s_input.

  ENDMETHOD.

ENDCLASS.
