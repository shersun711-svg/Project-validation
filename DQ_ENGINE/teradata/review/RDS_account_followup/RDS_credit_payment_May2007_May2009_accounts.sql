/* Read-only Teradata SQL: full higher-threshold account list for CDAO.
   Field: CUST_ALL_C_PYMTS_CR_AVG_L6M_AMT.
   Higher setting: absolute change >= 2,000 AND relative change >= 75%.
   Previous zero: absolute threshold only. Includes increases and decreases.
   Uses the confirmed special-code list from the original investigation.
   Expected historical counts: May 2007 = 3,421; May 2009 = 3,480.
   Reconcile counts before sending; current source changes can alter results.
   Source grain must remain one row per AGMT_ID/calendar month.
*/
WITH source_values AS
(
    SELECT
        AGMT_ID,
        CAST(FACT_DT AS DATE) AS POU_DT,
        CAST(CUST_ALL_C_PYMTS_CR_AVG_L6M_AMT AS FLOAT) AS FIELD_VALUE
    FROM LAB_T_ORION_MVT.VW_RDS_PHASE2_FACT
    WHERE CAST(FACT_DT AS DATE) IN
          (DATE '2007-04-30', DATE '2007-05-31',
           DATE '2009-04-30', DATE '2009-05-31')
),
valid_values AS
(
    SELECT AGMT_ID, POU_DT, FIELD_VALUE
    FROM source_values
    WHERE FIELD_VALUE IS NOT NULL
      AND FIELD_VALUE NOT IN
          (-99999, -999999, -999998, -99998, -99997,
           -9999, -9998, -999997, -999993, -999, -999995,
           999999, 999998, 999990, 99999, 99998,
           999.99, 999.88, 999, 9999, 9998)
)
SELECT
    C.POU_DT,
    C.AGMT_ID,
    P.FIELD_VALUE AS PREVIOUS_VALUE,
    C.FIELD_VALUE AS CURRENT_VALUE
FROM valid_values C
INNER JOIN valid_values P
    ON P.AGMT_ID = C.AGMT_ID
   AND P.POU_DT = ADD_MONTHS(C.POU_DT, -1)
WHERE C.POU_DT IN (DATE '2007-05-31', DATE '2009-05-31')
  AND ABS(C.FIELD_VALUE - P.FIELD_VALUE) >= 2000
  AND
      (P.FIELD_VALUE = 0
       OR ABS((C.FIELD_VALUE - P.FIELD_VALUE)
              / NULLIFZERO(ABS(P.FIELD_VALUE))) >= 0.75)
ORDER BY C.POU_DT, C.AGMT_ID;
