CLASS zcl_txo_cpf DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Remove máscara (. - e espaços) e devolve só o que sobrou.
    CLASS-METHODS normalize
      IMPORTING iv_cpf        TYPE clike
      RETURNING VALUE(rv_cpf) TYPE string.

    " CPF válido: 11 dígitos numéricos, não todos iguais, dígitos verificadores
    " corretos (módulo 11). Recebe o CPF com ou sem máscara.
    CLASS-METHODS is_valid
      IMPORTING iv_cpf          TYPE clike
      RETURNING VALUE(rv_valid) TYPE abap_boolean.

    " Máscara para exibição (LGPD): ***.XXX.XXX-** (mostra só os 6 dígitos do meio).
    CLASS-METHODS mask
      IMPORTING iv_cpf         TYPE clike
      RETURNING VALUE(rv_mask) TYPE string.

  PRIVATE SECTION.
    " Dígito verificador para os n primeiros dígitos (pesos n+1 ... 2)
    CLASS-METHODS check_digit
      IMPORTING iv_digits       TYPE string
      RETURNING VALUE(rv_digit) TYPE i.
ENDCLASS.


CLASS zcl_txo_cpf IMPLEMENTATION.

  METHOD normalize.
    rv_cpf = replace( val = condense( CONV string( iv_cpf ) ) pcre = `[.\-/ ]` with = `` occ = 0 ).
  ENDMETHOD.


  METHOD check_digit.
    DATA lv_sum TYPE i.
    DATA lv_i   TYPE i.
    DATA(lv_len)    = strlen( iv_digits ).
    DATA(lv_weight) = lv_len + 1.
    WHILE lv_i < lv_len.
      lv_sum    = lv_sum + CONV i( substring( val = iv_digits off = lv_i len = 1 ) ) * lv_weight.
      lv_weight = lv_weight - 1.
      lv_i      = lv_i + 1.
    ENDWHILE.
    DATA(lv_rest) = lv_sum MOD 11.
    rv_digit = COND #( WHEN lv_rest < 2 THEN 0 ELSE 11 - lv_rest ).
  ENDMETHOD.


  METHOD is_valid.
    rv_valid = abap_false.
    DATA(lv_cpf) = normalize( iv_cpf ).

    IF NOT matches( val = lv_cpf pcre = `\d{11}` ).
      RETURN.
    ENDIF.
    " Sequências de um só dígito (000...0 a 999...9) passam no cálculo mas são inválidas
    IF matches( val = lv_cpf pcre = `(\d)\1{10}` ).
      RETURN.
    ENDIF.

    DATA(lv_d1) = check_digit( substring( val = lv_cpf off = 0 len = 9 ) ).
    DATA(lv_d2) = check_digit( substring( val = lv_cpf off = 0 len = 10 ) ).
    IF lv_d1 = CONV i( substring( val = lv_cpf off = 9  len = 1 ) )
       AND lv_d2 = CONV i( substring( val = lv_cpf off = 10 len = 1 ) ).
      rv_valid = abap_true.
    ENDIF.
  ENDMETHOD.


  METHOD mask.
    DATA(lv_cpf) = normalize( iv_cpf ).
    IF strlen( lv_cpf ) <> 11.
      rv_mask = `***.***.***-**`.
      RETURN.
    ENDIF.
    rv_mask = |***.{ substring( val = lv_cpf off = 3 len = 3 ) }.{ substring( val = lv_cpf off = 6 len = 3 ) }-**|.
  ENDMETHOD.

ENDCLASS.

