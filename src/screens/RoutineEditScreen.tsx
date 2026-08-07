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

type DeleteState = 'idle' | 'confirming'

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
      setExercises(rows.map((r) => ({
        draftKey: nextDraftKey(),
        dbId: r.id,
        exerciseId: r.exerciseId,
        targetSets: r.targetSets,
        repTargetText: r.repTarget.text,
        section: r.section ?? '',
        note: r.note,
      })))
      setLoaded(true)
    }

    void load()
    return () => { cancelled = true }
  }, [routineId])

  if (!loaded) return null

  const move = (index: number, dir: -1 | 1) => {
    const target = index + dir
    if (target < 0 || target >= exercises.length) return
    setExercises((prev) => {
      const next = [...prev]
      const tmp = next[index]!
      next[index] = next[target]!
      next[target] = tmp
      return next
    })
  }

  const updateExercise = (draftKey: string, patch: Partial<ExerciseDraft>) => {
    setExercises((prev) => prev.map((e) => (e.draftKey === draftKey ? { ...e, ...patch } : e)))
  }

  const removeExercise = (draftKey: string) => {
    setExercises((prev) => prev.filter((e) => e.draftKey !== draftKey))
  }

  const addExercise = (exerciseId: string) => {
    setPicking(false)
    setExercises((prev) => [...prev, {
      draftKey: nextDraftKey(),
      dbId: null,
      exerciseId,
      targetSets: 3,
      repTargetText: '',
      section: '',
      note: '',
    }])
  }

  const canSave = name.trim() !== '' && !saving

  const handleSave = async () => {
    setSaving(true)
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
    } finally {
      setSaving(false)
    }
  }

  const handleConfirmDelete = async () => {
    if (routineId === null) return
    await softDeleteRoutine(routineId)
    onDone()
  }

  // Group consecutive entries by section, per spec §2.2. This only renders
  // a heading when the section value actually changes — an ungrouped run
  // (section === null) gets no heading, which is what keeps it reading as
  // "first and separate" rather than a group of its own.
  let lastSection: string | null | undefined
  const rendered = exercises.map((ex, index) => {
    const section = ex.section.trim() === '' ? null : ex.section.trim()
    const showHeading = section !== lastSection
    lastSection = section
    return { ex, index, section, showHeading }
  })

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
              {rendered.map(({ ex, index, section, showHeading }) => {
                const label = exerciseById(ex.exerciseId)?.name ?? ex.exerciseId
                return (
                  <li key={ex.draftKey}>
                    {showHeading && section !== null && (
                      <h3 className={styles.groupHeading}>{section}</h3>
                    )}
                    <div data-testid="routine-exercise-item" className={styles.exerciseItem}>
                      <div className={styles.exerciseHead}>
                        <span className={styles.exerciseName}>{label}</span>
                        <div className={styles.moveButtons}>
                          <Button
                            testId="move-up"
                            variant="quiet"
                            disabled={index === 0}
                            ariaLabel={`Move ${label} up`}
                            onClick={() => move(index, -1)}
                          >
                            ▲
                          </Button>
                          <Button
                            testId="move-down"
                            variant="quiet"
                            disabled={index === exercises.length - 1}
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
        </div>

        {routineId !== null && (
          <Card muted>
            {deleteState === 'idle' && (
              <Button testId="delete-routine" variant="quiet" onClick={() => setDeleteState('confirming')}>
                Delete routine
              </Button>
            )}
            {deleteState === 'confirming' && (
              <div className={styles.confirmRow}>
                <Button testId="confirm-delete-routine" variant="quiet" onClick={() => void handleConfirmDelete()}>
                  Delete routine
                </Button>
                <Button testId="cancel-delete-routine" variant="quiet" onClick={() => setDeleteState('idle')}>
                  Cancel
                </Button>
              </div>
            )}
          </Card>
        )}
      </div>

      {picking && <ExercisePicker onPick={addExercise} onCancel={() => setPicking(false)} />}
    </div>
  )
}
