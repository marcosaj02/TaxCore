CLASS zcl_txo_validity DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Fim de vigência "aberto" (valid_to vazio) = 31.12.9999
    CONSTANTS gc_open_end TYPE d VALUE '99991231'.

    " Devolve 99991231 quando o fim de vigência está vazio
    CLASS-METHODS end_of
      IMPORTING iv_to        TYPE d
      RETURNING VALUE(rv_to) TYPE d.

    " Início obrigatório e início <= fim (fim vazio = aberto)
    CLASS-METHODS is_valid_range
      IMPORTING iv_from      TYPE d
                iv_to        TYPE d
      RETURNING VALUE(rv_ok) TYPE abap_boolean.

    " Dois intervalos fechados se sobrepõem (inclui tocar na mesma data)
    CLASS-METHODS overlaps
      IMPORTING iv_from1          TYPE d
                iv_to1            TYPE d
                iv_from2          TYPE d
                iv_to2            TYPE d
      RETURNING VALUE(rv_overlap) TYPE abap_boolean.

    " O intervalo do filho está contido no intervalo do pai
    CLASS-METHODS is_inside
      IMPORTING iv_from          TYPE d
                iv_to            TYPE d
                iv_pfrom         TYPE d
                iv_pto           TYPE d
      RETURNING VALUE(rv_inside) TYPE abap_boolean.
ENDCLASS.



CLASS ZCL_TXO_VALIDITY IMPLEMENTATION.


  METHOD end_of.
    IF iv_to IS INITIAL.
      rv_to = gc_open_end.
    ELSE.
      rv_to = iv_to.
    ENDIF.
  ENDMETHOD.


  METHOD is_valid_range.
    rv_ok = abap_false.
    IF iv_from IS INITIAL.
      RETURN.
    ENDIF.
    IF iv_from <= end_of( iv_to ).
      rv_ok = abap_true.
    ENDIF.
  ENDMETHOD.


  METHOD overlaps.
    rv_overlap = abap_false.
    IF iv_from1 IS INITIAL OR iv_from2 IS INITIAL.
      RETURN.
    ENDIF.
    IF iv_from1 <= end_of( iv_to2 ) AND iv_from2 <= end_of( iv_to1 ).
      rv_overlap = abap_true.
    ENDIF.
  ENDMETHOD.


  METHOD is_inside.
    rv_inside = abap_false.
    IF iv_from IS INITIAL.
      RETURN.
    ENDIF.
    IF iv_from >= iv_pfrom AND end_of( iv_to ) <= end_of( iv_pto ).
      rv_inside = abap_true.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
