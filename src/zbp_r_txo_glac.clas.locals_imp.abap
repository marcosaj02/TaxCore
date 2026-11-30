CLASS lsc_zr_txo_glac DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.


CLASS lsc_zr_txo_glac IMPLEMENTATION.

  METHOD save_modified.
    zcl_txo_audit=>log_rows( iv_type = 'GLAC' iv_key_field = 'GLACUUID' iv_action = 'CREATE' it_rows = create-glac ).
    zcl_txo_audit=>log_rows( iv_type = 'GLAC' iv_key_field = 'GLACUUID' iv_action = 'UPDATE' it_rows = update-glac ).
    zcl_txo_audit=>log_rows( iv_type = 'GLAC' iv_key_field = 'GLACUUID' iv_action = 'DELETE' it_rows = delete-glac ).
  ENDMETHOD.

ENDCLASS.


CLASS lhc_Glac DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Glac RESULT result.

    METHODS SetDefaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Glac~SetDefaults.

    METHODS ValidateGlac FOR VALIDATE ON SAVE
      IMPORTING keys FOR Glac~ValidateGlac.

    METHODS UploadFile FOR MODIFY
      IMPORTING keys FOR ACTION Glac~UploadFile.

    METHODS Atualizar FOR MODIFY
      IMPORTING keys FOR ACTION Glac~Atualizar.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Glac RESULT result.
ENDCLASS.


CLASS lhc_Glac IMPLEMENTATION.

  METHOD get_global_authorizations.
    " PLACEHOLDER: libera tudo (IAM na Fase 6).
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
    READ ENTITIES OF zr_txo_glac IN LOCAL MODE
      ENTITY Glac
        FIELDS ( Status Origin ChartOfAccounts GlAccount AccountGroup IsBlocked )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_gl).

    DATA lt_update TYPE TABLE FOR UPDATE zr_txo_glac.
    LOOP AT lt_gl INTO DATA(ls_gl).
      DATA(lv_chart)  = to_upper( condense( ls_gl-ChartOfAccounts ) ).
      DATA(lv_acc)    = to_upper( condense( ls_gl-GlAccount ) ).
      DATA(lv_grp)    = to_upper( condense( ls_gl-AccountGroup ) ).
      DATA(lv_blk)    = to_upper( condense( ls_gl-IsBlocked ) ).
      DATA(lv_status) = COND #( WHEN ls_gl-Status IS INITIAL THEN 'A' ELSE ls_gl-Status ).
      DATA(lv_origin) = COND #( WHEN ls_gl-Origin IS INITIAL THEN 'U' ELSE ls_gl-Origin ).

      IF lv_chart <> ls_gl-ChartOfAccounts OR lv_acc <> ls_gl-GlAccount OR lv_grp <> ls_gl-AccountGroup
         OR lv_blk <> ls_gl-IsBlocked OR lv_status <> ls_gl-Status OR lv_origin <> ls_gl-Origin.
        APPEND VALUE #( %tky            = ls_gl-%tky
                        ChartOfAccounts = lv_chart
                        GlAccount       = lv_acc
                        AccountGroup    = lv_grp
                        IsBlocked       = lv_blk
                        Status          = lv_status
                        Origin          = lv_origin
                        %control        = VALUE #( ChartOfAccounts = if_abap_behv=>mk-on
                                                   GlAccount = if_abap_behv=>mk-on
                                                   AccountGroup = if_abap_behv=>mk-on
                                                   IsBlocked = if_abap_behv=>mk-on
                                                   Status = if_abap_behv=>mk-on
                                                   Origin = if_abap_behv=>mk-on ) )
          TO lt_update.
      ENDIF.
    ENDLOOP.

    CHECK lt_update IS NOT INITIAL.
    MODIFY ENTITIES OF zr_txo_glac IN LOCAL MODE
      ENTITY Glac
        UPDATE FROM lt_update.
  ENDMETHOD.


  METHOD ValidateGlac.
    " ORG-VAL-054: plano de contas + conta únicos por vigência. O bloqueio da conta
    " (X) impede novos vínculos (conferido no ACCLINK).
    READ ENTITIES OF zr_txo_glac IN LOCAL MODE
      ENTITY Glac
        FIELDS ( ChartOfAccounts GlAccount GlName AccountGroup IsBlocked ValidFrom ValidTo )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_gl).

    DATA lv_text   TYPE string.
    DATA lv_cnt    TYPE i.
    DATA lv_init   TYPE d.
    DATA lv_chart4 TYPE c LENGTH 4.
    DATA lv_acc10  TYPE c LENGTH 10.

    LOOP AT lt_gl INTO DATA(ls_gl).
      CLEAR lv_text.
      lv_chart4 = ls_gl-ChartOfAccounts.
      lv_acc10  = ls_gl-GlAccount.

      IF NOT matches( val = condense( ls_gl-ChartOfAccounts ) pcre = `[0-9A-Z]{1,4}` ).
        lv_text = |Plano de contas: até 4 letras ou números.|.
      ELSEIF NOT matches( val = condense( ls_gl-GlAccount ) pcre = `[0-9A-Z]{1,10}` ).
        lv_text = |Conta: até 10 letras ou números.|.
      ELSEIF ls_gl-GlName IS INITIAL.
        lv_text = |Informe o nome da conta.|.
      ELSEIF ls_gl-IsBlocked IS NOT INITIAL AND ls_gl-IsBlocked <> 'X'.
        lv_text = |Bloqueada: use X ou deixe vazio.|.
      ELSEIF ls_gl-ValidTo IS NOT INITIAL AND ls_gl-ValidTo < cl_abap_context_info=>get_system_date( )
         AND zcl_txo_del_guard=>reason( iv_entity = 'GLAC' iv_uuid = ls_gl-GlacUuid ) IS NOT INITIAL.
        lv_text = |Em uso: não encerre a vigência.|.
      ELSEIF zcl_txo_validity=>is_valid_range( iv_from = ls_gl-ValidFrom iv_to = ls_gl-ValidTo ) = abap_false.
        lv_text = |Vigência: início > fim ou ausente.|.
      ELSE.
        DATA(lv_to_eff) = zcl_txo_validity=>end_of( ls_gl-ValidTo ).
        SELECT COUNT( * )
          FROM ztxo_glac
          WHERE chart_of_accounts =  @lv_chart4
            AND gl_account        =  @lv_acc10
            AND glac_uuid         <> @ls_gl-GlacUuid
            AND status            IN ( 'A', 'N', 'V' )
            AND valid_from        <= @lv_to_eff
            AND ( valid_to = @lv_init OR valid_to >= @ls_gl-ValidFrom )
          INTO @lv_cnt.
        IF lv_cnt > 0.
          lv_text = |Conta já cadastrada na vigência.|.
        ENDIF.
      ENDIF.

      IF lv_text IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_gl-%tky ) TO failed-glac.
        APPEND VALUE #( %tky = ls_gl-%tky
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text )
                        %element-GlAccount = if_abap_behv=>mk-on )
          TO reported-glac.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD get_instance_features.
    READ ENTITIES OF zr_txo_glac IN LOCAL MODE
      ENTITY Glac FIELDS ( GlacUuid ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_feat).
    result = VALUE #( FOR r IN lt_feat
      ( %tky    = r-%tky
        %delete = COND #( WHEN zcl_txo_del_guard=>reason( iv_entity = 'GLAC' iv_uuid = r-GlacUuid ) IS INITIAL
                          THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.


  METHOD Atualizar.
    " Ação vazia: serve só para a tela reler a lista.
  ENDMETHOD.


  METHOD UploadFile.
    LOOP AT keys INTO DATA(ls_key).
      zcl_txo_load_start=>create_job(
        EXPORTING iv_entity_type = 'GLAC'
                  iv_file_name   = CONV string( ls_key-%param-_File-FileName )
                  iv_mime_type   = CONV string( ls_key-%param-_File-MimeType )
                  iv_content     = ls_key-%param-_File-FileContent
        IMPORTING ev_ok          = DATA(lv_ok2)
                  ev_text        = DATA(lv_text2) ).

      IF lv_ok2 = abap_true.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-success
                                                      text     = lv_text2 ) )
          TO reported-glac.
      ELSE.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-glac.
        APPEND VALUE #( %cid = ls_key-%cid
                        %msg = new_message_with_text( severity = if_abap_behv_message=>severity-error
                                                      text     = lv_text2 ) )
          TO reported-glac.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

