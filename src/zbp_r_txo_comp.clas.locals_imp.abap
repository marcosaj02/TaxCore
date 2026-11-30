CLASS lsc_zr_txo_comp DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_comp IMPLEMENTATION.

  METHOD save_modified.
    " ORG-VAL-050: toda alteração gera auditoria. Só INSERT, sem COMMIT.
    zcl_txo_audit=>log_rows( iv_type = 'COMP' iv_key_field = 'COMPUUID' iv_action = 'CREATE' it_rows = create-comp ).
    zcl_txo_audit=>log_rows( iv_type = 'COMP' iv_key_field = 'COMPUUID' iv_action = 'UPDATE' it_rows = update-comp ).
    zcl_txo_audit=>log_rows( iv_type = 'COMP' iv_key_field = 'COMPUUID' iv_action = 'DELETE' it_rows = delete-comp ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Comp DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Comp RESULT result.

    METHODS SetDefaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Comp~SetDefaults.

    METHODS ValidateComp FOR VALIDATE ON SAVE
      IMPORTING keys FOR Comp~ValidateComp.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Comp~UploadFile.

    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION Comp~Atualizar.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Comp RESULT result.
ENDCLASS.


CLASS lhc_Comp IMPLEMENTATION.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera tudo. Substituir por AUTHORITY-CHECK no objeto ZTXO_ORG
    " (ACTVT) quando o IAM (Fase 6) for implementado.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%action-Edit = if_abap_behv=>mk-on.
      result-%action-Edit = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
                                    THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%delete = if_abap_behv=>mk-on.
      result-%delete = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_delete ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%update = if_abap_behv=>mk-on.
      result-%update = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_change ) = abap_true
                               THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
    IF requested_authorizations-%action-UploadFile = if_abap_behv=>mk-on.
      result-%action-UploadFile = COND #( WHEN zcl_txo_auth=>check_org( iv_actvt = zcl_txo_auth=>gc_create ) = abap_true
                                          THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    ENDIF.
  ENDMETHOD.


  METHOD SetDefaults.
    " Status A (ativo) e origem U (usuário/carga) na criação; códigos em maiúsculas.
    READ ENTITIES OF zr_txo_comp IN LOCAL MODE
      ENTITY Comp
        FIELDS ( Status Origin CompanyCode Country Currency ChartOfAccounts )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_comp).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_comp.
    LOOP AT lt_comp INTO DATA(ls_comp).
      DATA(lv_code)   = to_upper( condense( ls_comp-CompanyCode ) ).
      DATA(lv_ctry)   = to_upper( condense( ls_comp-Country ) ).
      DATA(lv_curr)   = to_upper( condense( ls_comp-Currency ) ).
      DATA(lv_chart)  = to_upper( condense( ls_comp-ChartOfAccounts ) ).
      DATA(lv_status) = COND #( WHEN ls_comp-Status IS INITIAL THEN 'A' ELSE ls_comp-Status ).
      DATA(lv_origin) = COND #( WHEN ls_comp-Origin IS INITIAL THEN 'U' ELSE ls_comp-Origin ).

      IF lv_code <> ls_comp-CompanyCode OR lv_ctry <> ls_comp-Country OR lv_curr <> ls_comp-Currency
         OR lv_chart <> ls_comp-ChartOfAccounts OR lv_status <> ls_comp-Status OR lv_origin <> ls_comp-Origin.
        APPEND VALUE #( %tky            = ls_comp-%tky
                        CompanyCode     = lv_code
                        Country         = lv_ctry
                        Currency        = lv_curr
                        ChartOfAccounts = lv_chart
                        Status          = lv_status
                        Origin          = lv_origin
                        %control        = VALUE #( CompanyCode = if_abap_behv=>mk-on
                                                   Country = if_abap_behv=>mk-on
                                                   Currency = if_abap_behv=>mk-on
                                                   ChartOfAccounts = if_abap_behv=>mk-on
                                                   Status = if_abap_behv=>mk-on
                                                   Origin = if_abap_behv=>mk-on ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.
    MODIFY ENTITIES OF zr_txo_comp IN LOCAL MODE
      ENTITY Comp
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateComp.
    " ORG-VAL-051: código único por vigência; nome, país e moeda obrigatórios.
    READ ENTITIES OF zr_txo_comp IN LOCAL MODE
      ENTITY Comp
        FIELDS ( CompanyCode CompanyName Country Currency ChartOfAccounts ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_comp).

    DATA lv_text TYPE string.
    DATA lv_cnt  TYPE i.
    DATA lv_init TYPE d.
    DATA lv_code4 TYPE c LENGTH 4.

    LOOP AT lt_comp INTO DATA(ls_comp).
      CLEAR lv_text.
      IF NOT matches( val = condense( ls_comp-CompanyCode ) pcre = `[0-9A-Z]{1,4}` ).
        lv_text = |Empresa: use até 4 letras ou números.|.
      ELSEIF ls_comp-CompanyName IS INITIAL.
        lv_text = |Informe o nome da empresa.|.
      ELSEIF NOT matches( val = condense( ls_comp-Country ) pcre = `[A-Z]{2,3}` ).
        lv_text = |País: informe o código (ex.: BRA).|.
      ELSEIF NOT matches( val = condense( ls_comp-Currency ) pcre = `[A-Z]{3,5}` ).
        lv_text = |Moeda: informe o código (ex.: BRL).|.
      ELSEIF ls_comp-ChartOfAccounts IS NOT INITIAL
         AND NOT matches( val = condense( ls_comp-ChartOfAccounts ) pcre = `[0-9A-Z]{1,4}` ).
        lv_text = |Plano de contas: até 4 letras ou números.|.
      ELSEIF ls_comp-ValidTo IS NOT INITIAL AND ls_comp-ValidTo < cl_abap_context_info=>get_system_date( )
         AND zcl_txo_del_guard=>reason( iv_entity = 'COMP' iv_uuid = ls_comp-CompUuid ) IS NOT INITIAL.
        lv_text = |Em uso: não encerre a vigência.|.
      ELSEIF zcl_txo_validity=>is_valid_range( iv_from = ls_comp-ValidFrom iv_to = ls_comp-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        lv_code4 = ls_comp-CompanyCode.
        DATA(lv_to_eff) = zcl_txo_validity=>end_of( ls_comp-ValidTo ).
        SELECT COUNT( * )
          FROM ztxo_comp
          WHERE company_code =  @lv_code4
            AND comp_uuid    <> @ls_comp-CompUuid
            AND status       IN ( 'A', 'N', 'V' )
            AND valid_from   <= @lv_to_eff
            AND ( valid_to = @lv_init OR valid_to >= @ls_comp-ValidFrom )
          INTO @lv_cnt.
        IF lv_cnt > 0.
          lv_text = |Empresa já cadastrada na vigência.|.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_comp-%tky ) TO failed-comp.
        APPEND VALUE #( %tky = ls_comp-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text )
                        %element-CompanyCode = if_abap_behv=>mk-on )
          TO reported-comp.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_instance_features.
    " Excluir só se não houver referências (regras em ZCL_TXO_DEL_GUARD).
    READ ENTITIES OF zr_txo_comp IN LOCAL MODE
      ENTITY Comp FIELDS ( CompUuid ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %delete = COND #( WHEN zcl_txo_del_guard=>reason( iv_entity = 'COMP' iv_uuid = r-CompUuid ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista (efeito colateral declarado no BDEF).
  ENDMETHOD.


  METHOD UploadFile.
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'COMP'
                  iv_file_name   = CONV string( ls_key-%param-_File-FileName )
                  iv_mime_type   = CONV string( ls_key-%param-_File-MimeType )
                  iv_content     = ls_key-%param-_File-FileContent
        IMPORTING ev_ok          = DATA(lv_ok)
                  ev_text        = DATA(lv_text) ).

      IF lv_ok = abap_true.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                      text     = lv_text ) )
          TO reported-comp.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-comp.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text ) )
          TO reported-comp.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

