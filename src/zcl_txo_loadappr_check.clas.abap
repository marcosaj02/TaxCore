CLASS zcl_txo_loadappr_check DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.

  PRIVATE SECTION.
    DATA mo_out TYPE REF TO if_oo_adt_classrun_out.
    DATA mv_job TYPE sysuuid_x16.

    METHODS new_job.
    METHODS st
      RETURNING VALUE(rv) TYPE string.
    METHODS other_user.
    METHODS go
      IMPORTING iv_t TYPE string iv_op TYPE string iv_reason TYPE string OPTIONAL.
ENDCLASS.


CLASS zcl_txo_loadappr_check IMPLEMENTATION.

  METHOD new_job.
    DATA(lv_nl) = cl_abap_char_utilities=>newline.
    DATA(lv_csv) = `root_cnpj;group_name;description;profile_type;valid_from;valid_to;action` && lv_nl &&
                   `LOAD0001;Grupo da carga;Teste de carga;PROP;2026-01-01;;`.
    DATA(lv_xml) = cl_abap_conv_codepage=>create_out( codepage = 'UTF-8' )->convert( source = lv_csv ).
    MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
      CREATE FIELDS ( EntityType FileName FileContent )
      WITH VALUE #( ( %cid = 'J1' EntityType = `ROOT` FileName = `teste_root.csv` FileContent = lv_xml ) )
      MAPPED DATA(m) FAILED DATA(f) REPORTED DATA(r).
    COMMIT ENTITIES.
    SELECT job_uuid FROM ztxo_upljob WHERE file_name = 'teste_root.csv' ORDER BY created_at DESCENDING INTO @mv_job UP TO 1 ROWS.
    ENDSELECT.
  ENDMETHOD.

  METHOD st.
    SELECT SINGLE status FROM ztxo_upljob WHERE job_uuid = @mv_job INTO @DATA(lv_s).
    rv = lv_s.
  ENDMETHOD.

  METHOD other_user.
    UPDATE ztxo_approval SET requested_by = 'OUTRO' WHERE object_type = 'LOAD' AND status = 'P'.
    COMMIT WORK.
  ENDMETHOD.

  METHOD go.
    DATA(ls_p) = VALUE za_txo_reason( Reason = iv_reason ).
    CASE iv_op.
      WHEN 'VALIDATE'.
        MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
          EXECUTE Validate FROM VALUE #( ( JobUuid = mv_job ) ) FAILED DATA(f) REPORTED DATA(r).
      WHEN 'COMMIT'.
        MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
          EXECUTE CommitLoad FROM VALUE #( ( JobUuid = mv_job ) ) FAILED f REPORTED r.
      WHEN 'APPROVE'.
        MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
          EXECUTE ApproveLoad FROM VALUE #( ( JobUuid = mv_job %param = ls_p ) ) FAILED f REPORTED r.
      WHEN 'REJECT'.
        MODIFY ENTITIES OF zr_txo_upljob ENTITY Job
          EXECUTE RejectLoad FROM VALUE #( ( JobUuid = mv_job %param = ls_p ) ) FAILED f REPORTED r.
    ENDCASE.
    DATA(lv_msg) = ``.
    LOOP AT r-job INTO DATA(ls_r) WHERE %msg IS BOUND.
      lv_msg = lv_msg && ls_r-%msg->if_message~get_text( ) && | |.
    ENDLOOP.
    IF f-job IS NOT INITIAL.
      ROLLBACK ENTITIES.
      mo_out->write( |[{ iv_t }] RECUSADO: { COND string( WHEN lv_msg IS INITIAL THEN `acao desabilitada pelo status` ELSE lv_msg ) }| ).
    ELSE.
      COMMIT ENTITIES RESPONSE OF zr_txo_upljob FAILED DATA(cf) REPORTED DATA(cr).
      mo_out->write( |[{ iv_t }] { COND string( WHEN cf-job IS NOT INITIAL THEN `FALHOU NO COMMIT` ELSE `OK: status ` && st( ) ) }| ).
    ENDIF.
  ENDMETHOD.

  METHOD if_oo_adt_classrun~main.
    mo_out = out.
    DATA(lv_since) = utclong_add( val = utclong_current( ) minutes = -2 ).
    SELECT COUNT( * ) FROM ztxo_root INTO @DATA(lv_r0).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_a0).

    out->write( |--- Mascaramento do CPF no payload ---| ).
    DATA(lv_pl) = `{"cpf":"11144477735","person_name":"Ana","email":"a@b.com"}`.
    out->write( |  { replace( val = lv_pl pcre = `("cpf"\s*:\s*")[^"]*(")` with = `$1***$2` occ = 0 ) }| ).

    out->write( |--- Cenario 1: validar, rejeitar ---| ).
    new_job( ).
    go( iv_t = `efetivar sem validar      ` iv_op = 'COMMIT' ).
    go( iv_t = `validar (raiz -> PA)      ` iv_op = 'VALIDATE' ).
    go( iv_t = `efetivar em PA            ` iv_op = 'COMMIT' ).
    go( iv_t = `aprovar a propria         ` iv_op = 'APPROVE' ).
    other_user( ).
    go( iv_t = `rejeitar sem comentario   ` iv_op = 'REJECT' ).
    go( iv_t = `rejeitar com comentario   ` iv_op = 'REJECT' iv_reason = `nao procede` ).
    go( iv_t = `validar depois de rejeitar` iv_op = 'VALIDATE' ).

    out->write( |--- Cenario 2: validar, aprovar, efetivar ---| ).
    new_job( ).
    go( iv_t = `validar (raiz -> PA)      ` iv_op = 'VALIDATE' ).
    other_user( ).
    go( iv_t = `aprovar (outro usuario)   ` iv_op = 'APPROVE' iv_reason = `ok` ).
    go( iv_t = `efetivar em AP            ` iv_op = 'COMMIT' ).
    SELECT SINGLE status FROM ztxo_root WHERE root_cnpj = 'LOAD0001' INTO @DATA(lv_new).
    out->write( |  raiz LOAD0001 criada com status { lv_new } (esperado N)| ).
    SELECT status, COUNT( * ) AS n FROM ztxo_approval WHERE object_type = 'LOAD' GROUP BY status INTO TABLE @DATA(lt_ap).
    LOOP AT lt_ap INTO DATA(ls_ap).
      out->write( |  solicitacoes LOAD situacao { ls_ap-status }: { ls_ap-n }| ).
    ENDLOOP.

    " limpeza
    DELETE FROM ztxo_root WHERE root_cnpj = 'LOAD0001'.
    DELETE FROM ztxo_uplitem WHERE job_uuid IN ( SELECT job_uuid FROM ztxo_upljob WHERE file_name = 'teste_root.csv' ).
    DELETE FROM ztxo_valissue WHERE source_uuid IN ( SELECT job_uuid FROM ztxo_upljob WHERE file_name = 'teste_root.csv' ).
    DELETE FROM ztxo_upljob WHERE file_name = 'teste_root.csv'.
    DELETE FROM ztxo_approval WHERE object_type = 'LOAD'.
    DELETE FROM ztxo_audit WHERE changed_at >= @lv_since.
    SELECT COUNT( * ) FROM ztxo_root INTO @DATA(lv_r1).
    SELECT COUNT( * ) FROM ztxo_approval INTO @DATA(lv_a1).
    out->write( |Limpeza: raizes { lv_r1 } (antes { lv_r0 }), solicitacoes { lv_a1 } (antes { lv_a0 })| ).
  ENDMETHOD.

ENDCLASS.

