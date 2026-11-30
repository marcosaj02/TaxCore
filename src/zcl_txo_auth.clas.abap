CLASS zcl_txo_auth DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " ATIVIDADES (ACTVT) usadas pelo módulo
    CONSTANTS: gc_display  TYPE c LENGTH 2 VALUE '03',
               gc_change   TYPE c LENGTH 2 VALUE '02',
               gc_create   TYPE c LENGTH 2 VALUE '01',
               gc_delete   TYPE c LENGTH 2 VALUE '06'.

    " A verificação real só vale quando o parâmetro GLOBAL AUTH_ENFORCE = TRUE.
    " Sem esse parâmetro, nada muda: o app segue liberado (evita trancar usuários antes
    " de os papéis do IAM estarem atribuídos).
    CLASS-METHODS is_enforced
      RETURNING VALUE(rv_enforced) TYPE abap_boolean.

    " Objeto ZTXO_ORG: a atividade é permitida para a raiz de CNPJ informada?
    " (raiz vazia = qualquer raiz). Liberado se a verificação não estiver ativa.
    CLASS-METHODS check_org
      IMPORTING iv_actvt     TYPE clike
                iv_root      TYPE clike OPTIONAL
      RETURNING VALUE(rv_ok) TYPE abap_boolean.

    " Objeto ZTXO_FUNC: função sensível (ex.: EXPORT_SENS = ver CPF completo e exportar
    " dados pessoais). Liberado se a verificação não estiver ativa.
    CLASS-METHODS check_func
      IMPORTING iv_func      TYPE clike
                iv_actvt     TYPE clike DEFAULT '16'
      RETURNING VALUE(rv_ok) TYPE abap_boolean.
ENDCLASS.


CLASS zcl_txo_auth IMPLEMENTATION.

  METHOD is_enforced.
    rv_enforced = zcl_txo_param_resolver=>get_boolean( iv_code = 'AUTH_ENFORCE' iv_cnpj = `` ).
  ENDMETHOD.


  METHOD check_org.
    IF is_enforced( ) = abap_false.
      rv_ok = abap_true.
      RETURN.
    ENDIF.

    DATA(lv_root) = to_upper( condense( CONV string( iv_root ) ) ).
    IF lv_root IS INITIAL.
      lv_root = `*`.
    ENDIF.
    DATA lv_root8 TYPE c LENGTH 8.
    DATA lv_act2  TYPE c LENGTH 2.
    lv_root8 = lv_root.
    lv_act2  = iv_actvt.

    AUTHORITY-CHECK OBJECT 'ZTXO_ORG'
      ID 'ZTXO_ROOT' FIELD lv_root8
      ID 'ACTVT'     FIELD lv_act2.
    rv_ok = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.


  METHOD check_func.
    IF is_enforced( ) = abap_false.
      rv_ok = abap_true.
      RETURN.
    ENDIF.

    DATA lv_func20 TYPE c LENGTH 20.
    DATA lv_act2   TYPE c LENGTH 2.
    lv_func20 = to_upper( condense( CONV string( iv_func ) ) ).
    lv_act2   = iv_actvt.

    AUTHORITY-CHECK OBJECT 'ZTXO_FUNC'
      ID 'ZTXO_FUNC' FIELD lv_func20
      ID 'ACTVT'     FIELD lv_act2.
    rv_ok = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

ENDCLASS.

