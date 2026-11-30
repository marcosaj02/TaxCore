CLASS zcl_txo_tree_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_txo_tree_check IMPLEMENTATION.

  METHOD if_oo_adt_classrun~main.
    SELECT NodeType, Code, NodeText, Status
      FROM zi_txo_tree
      INTO TABLE @DATA(lt_tree).
    out->write( |Nós lidos pela hierarquia: { lines( lt_tree ) } (esperado 3: 1 raiz e 2 CNPJs)| ).
    LOOP AT lt_tree INTO DATA(ls_n).
      out->write( |  { ls_n-NodeType } { ls_n-Code } { ls_n-NodeText } [{ ls_n-Status }]| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

