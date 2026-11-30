CLASS zcl_txo_inbound_test DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    METHODS call
      IMPORTING iv_t TYPE string iv_key TYPE string iv_body TYPE string.
ENDCLASS.


CLASS zcl_txo_inbound_test IMPLEMENTATION.

  METHOD call.
    DATA(ls_res) = zcl_txo_inbound_svc=>process( iv_key    = iv_key
                                                 iv_source = `TESTE`
                                                 iv_body   = iv_body
                                                 iv_hash   = zcl_txo_inbound_svc=>sha256_hex( iv_body ) ).
    mo_out->write( |[{ iv_t }] HTTP { ls_res-http_code }: { ls_res-response_json }| ).
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -1 ).
    SELECT COUNT( * ) FROM ztxo_inglog INTO @DATA(lv_log0).
    SELECT COUNT( * ) FROM ztxo_comp INTO @DATA(lv_comp0).
    out->write( |SHA-256 de teste tem { strlen( zcl_txo_inbound_svc=>sha256_hex( `abc` ) ) } caracteres (esperado 64)| ).

    DATA(lv_comp) = `{"entityType":"COMP","records":[` &&
      `{"company_code":"Z901","company_name":"Empresa push","country":"BRA","currency":"BRL","valid_from":"2026-01-01"},` &&
      `{"company_code":"Z902","company_name":"Sem pais","currency":"BRL","valid_from":"2026-01-01"}]}`.
    DATA(lv_plant) = `{"entityType":"PLANT","records":[` &&
      `{"plant":"P901","plant_name":"Centro push","company_code":"Z901","uf":"SP","valid_from":"2026-01-01"},` &&
      `{"plant":"P902","plant_name":"Centro sem empresa","company_code":"T999","valid_from":"2026-01-01"}]}`.

    call( iv_t = `lote COMP (1 ok, 1 erro)    ` iv_key = `CHAVE-1` iv_body = lv_comp ).
    SELECT COUNT( * ) FROM ztxo_comp WHERE company_code IN ( 'Z901', 'Z902' ) INTO @DATA(lv_c).
    out->write( |      empresas gravadas: { lv_c } (esperado 1)| ).
    call( iv_t = `lote PLANT (1 ok, 1 erro)   ` iv_key = `CHAVE-2` iv_body = lv_plant ).
    call( iv_t = `repetição da CHAVE-1         ` iv_key = `CHAVE-1` iv_body = lv_comp ).
    SELECT COUNT( * ) FROM ztxo_comp WHERE company_code IN ( 'Z901', 'Z902' ) INTO @DATA(lv_c2).
    SELECT COUNT( * ) FROM ztxo_inglog INTO @DATA(lv_log1).
    out->write( |      após a repetição: empresas { lv_c2 } (esperado 1), chamadas registradas { lv_log1 - lv_log0 } (esperado 2)| ).
    call( iv_t = `CHAVE-1 com outro conteúdo   ` iv_key = `CHAVE-1` iv_body = replace( val = lv_comp sub = `Empresa push` with = `Outro nome` ) ).
    call( iv_t = `entityType desconhecido      ` iv_key = `CHAVE-3` iv_body = `{"entityType":"XYZ","records":[{"a":"b"}]}` ).
    call( iv_t = `JSON inválido                ` iv_key = `CHAVE-4` iv_body = `{"entityType":"COMP","records":[` ).
    call( iv_t = `lista vazia                  ` iv_key = `CHAVE-5` iv_body = `{"entityType":"COMP","records":[]}` ).
    DATA(lv_big) = `{"entityType":"COMP","records":[`.
    DO 1001 TIMES.
      lv_big = lv_big && COND string( WHEN sy-index > 1 THEN `,` ) && `{"company_code":"Z9"}`.
    ENDDO.
    lv_big = lv_big && `]}`.
    call( iv_t = `1001 registros (limite 1000) ` iv_key = `CHAVE-6` iv_body = lv_big ).

    SELECT object_type, action, source FROM ztxo_audit WHERE changed_at >= @lv_since INTO TABLE @DATA(lt_aud).
    out->write( |Trilha de auditoria desta chamada: { lines( lt_aud ) } linhas, todas com origem PUSH? { xsdbool( NOT line_exists( lt_aud[ source = 'UI' ] ) ) }| ).
    LOOP AT lt_aud INTO DATA(ls_a).
      out->write( |  { ls_a-object_type } { ls_a-action } origem={ ls_a-source }| ).
    ENDLOOP.

    DELETE FROM ztxo_plant WHERE plant IN ( 'P901', 'P902' ).
    DELETE FROM ztxo_comp  WHERE company_code IN ( 'Z901', 'Z902' ).
    DELETE FROM ztxo_inglog WHERE source_system = 'TESTE'.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_inglog INTO @DATA(lv_log2).
    SELECT COUNT( * ) FROM ztxo_comp INTO @DATA(lv_comp2).
    out->write( |Depois da limpeza: chamadas registradas { lv_log2 } (antes { lv_log0 }), empresas { lv_comp2 } (antes { lv_comp0 })| ).
  ENDMETHOD.

ENDCLASS.

