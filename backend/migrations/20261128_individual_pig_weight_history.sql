-- Track each pig's own weigh-ins, starting from its batch acquisition date.
ALTER TABLE public.pigs
  ADD COLUMN IF NOT EXISTS weight_history JSONB NOT NULL DEFAULT '[]'::jsonb;

-- Backfill a single acquisition baseline per existing pig. In the current staging
-- data, every pig's stored weight matches its batch's start weight.
UPDATE public.pigs AS p
SET weight_history = jsonb_build_array(
  jsonb_build_object(
    'recorded_at', COALESCE(b.date_acquired::text, p.created_at::date::text),
    'weight', p.weight,
    'source', 'acquisition_baseline'
  )
)
FROM public.pig_batches AS b
WHERE p.batch_id = b.id
  AND p.weight IS NOT NULL
  AND COALESCE(jsonb_array_length(p.weight_history), 0) = 0;

CREATE OR REPLACE FUNCTION public.record_pig_weight_history()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  acquired_on date;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT date_acquired INTO acquired_on
    FROM public.pig_batches
    WHERE id = NEW.batch_id;

    IF COALESCE(jsonb_array_length(NEW.weight_history), 0) = 0 AND NEW.weight IS NOT NULL THEN
      NEW.weight_history := jsonb_build_array(
        jsonb_build_object(
          'recorded_at', COALESCE(acquired_on, NEW.created_at::date, CURRENT_DATE)::text,
          'weight', NEW.weight,
          'source', 'acquisition_baseline'
        )
      );
    END IF;
  ELSIF NEW.weight IS DISTINCT FROM OLD.weight THEN
    NEW.weight_history := COALESCE(OLD.weight_history, '[]'::jsonb) || jsonb_build_array(
      jsonb_build_object(
        'recorded_at', to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
        'weight', NEW.weight,
        'source', 'weigh_in'
      )
    );
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS pigs_weight_history_on_insert ON public.pigs;
CREATE TRIGGER pigs_weight_history_on_insert
BEFORE INSERT ON public.pigs
FOR EACH ROW
EXECUTE FUNCTION public.record_pig_weight_history();

DROP TRIGGER IF EXISTS pigs_weight_history_on_weight_update ON public.pigs;
CREATE TRIGGER pigs_weight_history_on_weight_update
BEFORE UPDATE OF weight ON public.pigs
FOR EACH ROW
EXECUTE FUNCTION public.record_pig_weight_history();
