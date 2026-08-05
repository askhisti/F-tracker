import styles from './RoutinesScreen.module.css'
import { PageHeader } from '../components/PageHeader'
import { EmptyState } from '../components/EmptyState'
import { Button } from '../components/Button'

export function RoutinesScreen() {
  return (
    <div data-testid="routines-screen" className={styles.screen}>
      <PageHeader title="Routines" />
      <EmptyState
        message="No routines yet. Build one and it'll be ready to start next time."
        action={
          <div className={styles.actionContainer}>
            <Button
              testId="new-routine"
              ariaLabel="New routine — available when routines arrive"
              variant="quiet"
              disabled
            >
              New routine
            </Button>
            <p className={styles.caption}>
              Routine building arrives in the next update.
            </p>
          </div>
        }
      />
    </div>
  )
}
