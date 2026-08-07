import { useEffect, useState } from 'react'
import { Button } from '../components/Button'
import { Card } from '../components/Card'
import { ExercisePicker } from '../components/ExercisePicker'
import { PageHeader } from '../components/PageHeader'
import {
  getRoutine, listRoutineExercises, saveRoutine, softDeleteRoutine,
} from '../db/repo'
import type { RoutineExerciseInput } from '../db/repo'
import { parseRepTarget } from '../engines/repTarget'
import { isContiguousBySection, regroupBySection, sectionHeadings, swapAt } from '../engines/routineSections'
import { exerciseById } from '../lib/exercises'
import type { RoutineKind } from '../types'
import styles from './RoutineEditScreen.module.css'

/**
 * One exercise slot as it exists only in this screen's local draft. `dbId`
 * is null for a slot added during this editing session (no row yet);
 * `draftKey` is a stable React key independent of that, since a brand-new
 * slot has no id to key on until Save.
 *
 * Per the Task 6 controller ruling: the whole routine — fields, add/remove/
 * reorder/edit of exercises — lives in this local draft and is written to
 * the database only on Save. Cancel simply discards it; no unsaved-changes
 * dialog, by design.
 */
interface ExerciseDraft {
  draftKey: string
  dbId: string | null
  exerciseId: string
  targetSets: number
  repTargetText: string
  section: string
  note: string
}

let draftKeySeq = 0
const nextDraftKey = () => `draft-${draftKeySeq++}`

type DeleteState = 'idle' | 'confirming' | 'deleting' | 'error'

export function RoutineEditScreen({ routineId, onDone }: {
  /** null means creating a brand-new routine with an empty draft. */
  routineId: string | null
  onDone: () => void
}) {
  const [loaded, setLoaded] = useState(routineId === null)
  const [name, setName] = useState('')
  const [subtitle, setSubtitle] = useState('')
  const [kind, setKind] = useState<RoutineKind>('training')
  const [estimatedMinutes, setEstimatedMinutes] = useState('')
  const [exercises, setExercises] = useState<ExerciseDraft[]>([])
  const [picking, setPicking] = useState(false)
  const [deleteState, setDeleteState] = useState<DeleteState>('idle')
  const [saving, setSaving] = useState(false)
  const [saveError, setSaveError] = useState(false)

  useEffect(() => {
    if (routineId === null) return
    const id = routineId
    let cancelled = false

    async function load() {
      const [routine, rows] = await Promise.all([
        getRoutine(id),
        listRoutineExercises(id),
      ])
      if (cancelled) return

      if (routine) {
        setName(routine.name)
        setSubtitle(routine.subtitle ?? '')
        setKind(routine.kind)
        setEstimatedMinutes(routine.estimatedMinutes === null ? '' : String(routine.estimatedMinutes))
      }
      // Repaired on load (Task 6 review round 3), in memory only — never
      // written back here. `listRoutineExercises` already guarantees this
      // at the storage boundary, but this screen's own load path stays
      // independently honest even if some future caller ever reaches
      // `exercises` a different way (e.g. a raw query, or a sync writer
      // that bypasses the repo layer entirely). A read must never silently
      // mutate stored data — the repaired order only persists if the user
      // goes on to Save.
      setExercises(regroupBySection(rows.map((r) => ({
        draftKey: nextDraftKey(),
        dbId: r.id,
        exerciseId: r.exerciseId,
        targetSets: r.targetSets,
        repTargetText: r.repTarget.text,
        section: r.section ?? '',
        note: r.note,
      }))))
      setLoaded(true)
    }

    void load()
    return () => { cancelled = true }
  }, [routineId])

  if (!loaded) return null

  /**
   * Swaps two adjacent entries — but refuses the swap outright if it would
   * violate the section-grouping invariant (Task 6 review item 1, "route
   * 1"): every section's entries, blank included, must stay a single
   * contiguous run, and the blank run — if any — must stay first. A
   * violating swap isn't undone after the fact; it never happens, so the
   * render is never even transiently wrong. This is why the buttons below
   * are disabled (not just at the list's ends) using the same check,
   * rather than a silent no-op click.
   */
  const move = (index: number, dir: -1 | 1) => {
    const target = index + dir
    if (target < 0 || target >= exercises.length) return
    const next = swapAt(exercises, index, target)
    if (!isContiguousBySection(next)) return
    setExercises(next)
  }

  /**
   * Regroups after a `section` edit ("route 2" of the same review item):
   * typing an existing section's exact name into an entry elsewhere in the
   * list moves it to sit with that section's other members instead of
   * interleaving into the middle of their run. Only a full, exact match
   * relocates anything — a partial in-progress value ("Kne...") is its own
   * distinct key, so normal typing does not jump around underneath the
   * user's cursor. Also restores the blank run to the front if the edit
   * left it (or part of it) elsewhere — e.g. clearing a section back to
   * blank on an entry that now sits after some other named section.
   */
  const updateExercise = (draftKey: string, patch: Partial<ExerciseDraft>) => {
    setExercises((prev) => {
      const updated = prev.map((e) => (e.draftKey === draftKey ? { ...e, ...patch } : e))
      return 'section' in patch ? regroupBySection(updated) : updated
    })
  }

  const removeExercise = (draftKey: string) => {
    setExercises((prev) => prev.filter((e) => e.draftKey !== draftKey))
  }

  /**
   * A newly added exercise always starts blank (no section chosen yet).
   * Appending it unconditionally would land it after any existing named
   * sections at the tail of the array — exactly the "blank run must be
   * first" half of the invariant, broken by the one call site that
   * introduces a blank value without going through `updateExercise`. So
   * this regroups too, the same as a section-field edit does.
   */
  const addExercise = (exerciseId: string) => {
    setPicking(false)
    setExercises((prev) => regroupBySection([...prev, {
      draftKey: nextDraftKey(),
      dbId: null,
      exerciseId,
      targetSets: 3,
      repTargetText: '',
      section: '',
      note: '',
    }]))
  }

  const canSave = name.trim() !== '' && !saving

  const handleSave = async () => {
    setSaving(true)
    setSaveError(false)
    try {
      const minutes = estimatedMinutes.trim() === '' ? NaN : Number(estimatedMinutes)
      const estimatedMinutesValue = Number.isFinite(minutes) && minutes > 0 ? Math.round(minutes) : null

      // A rest routine has no exercises by definition (spec §2.3) — if the
      // user switches kind to rest, any drafted exercise slots are dropped
      // on save rather than left as an inconsistent stored state.
      const exerciseInputs: RoutineExerciseInput[] = kind === 'rest' ? [] : exercises.map((e) => ({
        id: e.dbId,
        exerciseId: e.exerciseId,
        targetSets: Math.max(1, Math.round(e.targetSets) || 1),
        repTarget: parseRepTarget(e.repTargetText),
        section: e.section.trim() === '' ? null : e.section.trim(),
        note: e.note,
      }))

      await saveRoutine(
        routineId,
        {
          name: name.trim(),
          subtitle: subtitle.trim() === '' ? null : subtitle.trim(),
          kind,
          estimatedMinutes: estimatedMinutesValue,
        },
        exerciseInputs,
      )
      onDone()
    } catch {
      // A rejected write must not vanish as an unhandled promise rejection
      // (the same class of bug fixed in main.tsx) — the user taps Save,
      // nothing happens, and the draft is silently unsaved with no cue.
      setSaveError(true)
    } finally {
      setSaving(false)
    }
  }

  const handleConfirmDelete = async () => {
    if (routineId === null) return
    setDeleteState('deleting')
    try {
      await softDeleteRoutine(routineId)
      onDone()
    } catch {
      setDeleteState('error')
    }
  }

  // Group consecutive entries by section, per spec §2.2, via the shared
  // engine so the contiguity invariant (a section renders exactly once,
  // and only entries that actually carry it) is enforced by construction —
  // see engines/routineSections.ts and the Task 6 review fix for why this
  // used to be computed inline here and got it wrong.
  const headings = sectionHeadings(exercises)

  return (
    <div data-testid="routine-edit-screen" className={styles.screen}>
      <PageHeader title={routineId === null ? 'New routine' : 'Edit routine'} />

      <div className={styles.body}>
        <Card>
          <label className={styles.field}>
            <span className={styles.label}>Name</span>
            <input
              data-testid="routine-name"
              className={styles.input}
              value={name}
              onChange={(e) => setName(e.target.value)}
            />
          </label>

          <label className={styles.field}>
            <span className={styles.label}>Subtitle</span>
            <input
              data-testid="routine-subtitle"
              className={styles.input}
              placeholder="Optional"
              value={subtitle}
              onChange={(e) => setSubtitle(e.target.value)}
            />
          </label>

          <div className={styles.field}>
            <span className={styles.label}>Kind</span>
            <div className={styles.segmented} role="group" aria-label="Routine kind">
              <button
                type="button"
                data-testid="routine-kind-training"
                className={kind === 'training' ? styles.segmentActive : styles.segment}
                aria-pressed={kind === 'training'}
                onClick={() => setKind('training')}
              >
                Training
              </button>
              <button
                type="button"
                data-testid="routine-kind-rest"
                className={kind === 'rest' ? styles.segmentActive : styles.segment}
                aria-pressed={kind === 'rest'}
                onClick={() => setKind('rest')}
              >
                Rest
              </button>
            </div>
          </div>

          <label className={styles.field}>
            <span className={styles.label}>Estimated minutes</span>
            <input
              data-testid="routine-estimated-minutes"
              className={styles.input}
              type="number"
              min="0"
              inputMode="numeric"
              placeholder="Optional"
              value={estimatedMinutes}
              onChange={(e) => setEstimatedMinutes(e.target.value)}
            />
          </label>
        </Card>

        {kind === 'training' && (
          <Card>
            <h2 className={styles.sectionTitle}>Exercises</h2>

            <ul className={styles.exerciseList}>
              {exercises.map((ex, index) => {
                const label = exerciseById(ex.exerciseId)?.name ?? ex.exerciseId
                const heading = headings[index]!
                // Disabled not just at the list's ends, but wherever the
                // swap would split a named section's run (Task 6 review
                // item 1) — the button being clickable is itself a promise
                // that clicking it can't corrupt the grouping.
                const upDisabled = index === 0 || !isContiguousBySection(swapAt(exercises, index, index - 1))
                const downDisabled = index === exercises.length - 1
                  || !isContiguousBySection(swapAt(exercises, index, index + 1))
                return (
                  <li key={ex.draftKey}>
                    {heading !== null && (
                      <h3 className={styles.groupHeading}>{heading}</h3>
                    )}
                    <div data-testid="routine-exercise-item" className={styles.exerciseItem}>
                      <div className={styles.exerciseHead}>
                        <span className={styles.exerciseName}>{label}</span>
                        <div className={styles.moveButtons}>
                          <Button
                            testId="move-up"
                            variant="quiet"
                            disabled={upDisabled}
                            ariaLabel={`Move ${label} up`}
                            onClick={() => move(index, -1)}
                          >
                            ▲
                          </Button>
                          <Button
                            testId="move-down"
                            variant="quiet"
                            disabled={downDisabled}
                            ariaLabel={`Move ${label} down`}
                            onClick={() => move(index, 1)}
                          >
                            ▼
                          </Button>
                        </div>
                      </div>

                      <div className={styles.exerciseFields}>
                        <label className={styles.field}>
                          <span className={styles.label}>Target sets</span>
                          <input
                            data-testid="routine-exercise-sets"
                            className={styles.input}
                            type="number"
                            min="1"
                            inputMode="numeric"
                            value={ex.targetSets}
                            onChange={(e) => updateExercise(ex.draftKey, { targetSets: Number(e.target.value) })}
                          />
                        </label>

                        <label className={styles.field}>
                          <span className={styles.label}>Rep target</span>
                          <input
                            data-testid="routine-exercise-reps"
                            className={styles.input}
                            placeholder="e.g. 10 each leg"
                            value={ex.repTargetText}
                            onChange={(e) => updateExercise(ex.draftKey, { repTargetText: e.target.value })}
                          />
                        </label>

                        <label className={styles.field}>
                          <span className={styles.label}>Section</span>
                          <input
                            data-testid="routine-exercise-section"
                            className={styles.input}
                            placeholder="Optional"
                            value={ex.section}
                            onChange={(e) => updateExercise(ex.draftKey, { section: e.target.value })}
                          />
                        </label>

                        <label className={styles.field}>
                          <span className={styles.label}>Note</span>
                          <textarea
                            data-testid="routine-exercise-note"
                            className={styles.textarea}
                            placeholder="Optional"
                            value={ex.note}
                            onChange={(e) => updateExercise(ex.draftKey, { note: e.target.value })}
                          />
                        </label>
                      </div>

                      <Button
                        testId="remove-routine-exercise"
                        variant="quiet"
                        ariaLabel={`Remove ${label}`}
                        onClick={() => removeExercise(ex.draftKey)}
                      >
                        Remove
                      </Button>
                    </div>
                  </li>
                )
              })}
            </ul>

            <Button testId="add-routine-exercise" variant="quiet" fullWidth onClick={() => setPicking(true)}>
              + Add exercise
            </Button>
          </Card>
        )}

        <div className={styles.actions}>
          <Button testId="save-routine" fullWidth disabled={!canSave} onClick={() => void handleSave()}>
            Save routine
          </Button>
          <Button testId="cancel-routine-edit" variant="quiet" fullWidth onClick={onDone}>
            Cancel
          </Button>
          {saveError && (
            <p className={styles.errorText}>Could not save this routine. Nothing was lost — try again.</p>
          )}
        </div>

        {routineId !== null && (
          <Card muted>
            <p className={styles.dangerLabel}>Danger zone</p>
            <p className={styles.dangerCopy}>
              Deleting marks this routine and its exercises as deleted. This cannot be undone from the app.
            </p>

            {deleteState === 'idle' && (
              <Button testId="delete-routine" variant="quiet" onClick={() => setDeleteState('confirming')}>
                Delete routine
              </Button>
            )}

            {(deleteState === 'confirming' || deleteState === 'deleting') && (
              <div className={styles.confirmRow}>
                {/*
                  A different label at a different position from the idle
                  trigger above (Task 6 review item 7) — "Delete routine" and
                  "Delete permanently" never occupy the same rectangle, so a
                  reflexive double-tap on the same spot can't both open and
                  confirm the delete. Mirrors Settings' own
                  "Delete all data" -> "Delete everything" relabelling.
                */}
                <Button
                  testId="confirm-delete-routine"
                  variant="quiet"
                  disabled={deleteState === 'deleting'}
                  onClick={() => void handleConfirmDelete()}
                >
                  Delete permanently
                </Button>
                <Button
                  testId="cancel-delete-routine"
                  variant="quiet"
                  disabled={deleteState === 'deleting'}
                  onClick={() => setDeleteState('idle')}
                >
                  Cancel
                </Button>
              </div>
            )}

            {deleteState === 'error' && (
              <p className={styles.errorText}>Could not delete this routine. Try again.</p>
            )}
          </Card>
        )}
      </div>

      {picking && <ExercisePicker onPick={addExercise} onCancel={() => setPicking(false)} />}
    </div>
  )
}
