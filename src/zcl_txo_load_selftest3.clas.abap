CLASS zcl_txo_load_selftest3 DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    TYPES: BEGIN OF ty_payload,
             cnpj       TYPE string,
             legal_name TYPE string,
             valid_from TYPE string,
             valid_to   TYPE string,
           END OF ty_payload.
ENDCLASS.



CLASS ZCL_TXO_LOAD_SELFTEST3 IMPLEMENTATION.


  METHOD if_oo_adt_classrun~main.
    DATA(lt_cells) = VALUE zif_txo_load_entity=>ty_cells(
      ( col = 'cnpj'       val = '44838979000490' )
      ( col = 'legal_name' val = |ACME; "Matriz" Ltda – São João \\ filial| )
      ( col = 'valid_from' val = '2026-03-01' )
      ( col = 'valid_to'   val = '' ) ).

    DATA(lv_json) = zcl_txo_load_util=>to_json( lt_cells ).
    out->write( |JSON gerado: { lv_json }| ).

    DATA ls_payload TYPE ty_payload.
    TRY.
        xco_cp_json=>data->from_string( lv_json )->write_to( REF #( ls_payload ) ).
        out->write( |cnpj       = { ls_payload-cnpj }| ).
        out->write( |legal_name = { ls_payload-legal_name }| ).
        out->write( |valid_from = { ls_payload-valid_from }| ).
        out->write( |valid_to   = [{ ls_payload-valid_to }]| ).
        out->write( |Ida e volta preservou o texto? { xsdbool( ls_payload-legal_name = |ACME; "Matriz" Ltda – São João \\ filial| ) }| ).
      CATCH cx_root INTO DATA(lx).
        out->write( |ERRO ao reler o JSON: { lx->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
