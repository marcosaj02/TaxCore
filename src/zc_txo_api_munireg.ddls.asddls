@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'API de leitura - Inscrição municipal'
define view entity ZC_TXO_API_MUNIREG
  as select from ztxo_im
{
  key im_uuid            as ImUuid,
      cnpj_uuid          as CnpjUuid,
      municipality_code  as MunicipalityCode,
      municipal_reg      as MunicipalReg,
      valid_from         as ValidFrom,
      valid_to           as ValidTo,
      status             as Status,
      last_changed_at    as LastChangedAt
}
where status = 'A' or status = 'I'
