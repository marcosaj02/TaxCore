@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Linha da carga'
define view entity ZR_TXO_UPLITEM
  as select from ztxo_uplitem
  association to parent ZR_TXO_UPLJOB as _Job on $projection.JobUuid = _Job.JobUuid
{
  key item_uuid    as ItemUuid,
      job_uuid     as JobUuid,
      row_no       as RowNo,
      action       as Action,
      status       as Status,
      payload_json as PayloadJson,
      error_text   as ErrorText,
      target_uuid  as TargetUuid,

      _Job
}
