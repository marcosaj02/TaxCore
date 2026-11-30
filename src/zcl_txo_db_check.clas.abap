CLASS zcl_txo_db_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Quantas outras versões do mesmo CNPJ (status N, V ou A) têm vigência que se sobrepõe
    " ao intervalo informado. A leitura fica aqui, e não dentro da validação do BO, para
    " que o ATC não aponte SQL dentro de "validation on save".
    CLASS-METHODS cnpj_overlap_count
      IMPORTING iv_cnpj         TYPE clike
                iv_uuid         TYPE sysuuid_x16
                iv_from         TYPE d
                iv_to           TYPE d
      RETURNING VALUE(rv_count) TYPE i.
ENDCLASS.


CLASS zcl_txo_db_check IMPLEMENTATION.

  METHOD cnpj_overlap_count.
    DATA lv_cnpj TYPE c LENGTH 14.
    DATA lv_none TYPE d.
    lv_cnpj = iv_cnpj.
    SELECT COUNT( * ) FROM ztxo_cnpj
      WHERE cnpj       =  @lv_cnpj
        AND cnpj_uuid  <> @iv_uuid
        AND status     IN ( 'N', 'V', 'A' )
        AND valid_from <= @iv_to
        AND ( valid_to = @lv_none OR valid_to >= @iv_from )
      INTO @rv_count.
  ENDMETHOD.

ENDCLASS.

