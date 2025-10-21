# Philosophers - 42 Project

A multithreading simulation of the classic [Dining Philosophers Problem](https://en.wikipedia.org/wiki/Dining_philosophers_problem), implementing synchronization mechanisms to prevent deadlocks and starvation.

---

## Table of Contents

1. [Project Overview](#project-overview)
2. [Data Structures](#data-structures)
3. [Program Flow](#program-flow)
4. [Implementation Details](#implementation-details)
5. [Thread Management](#thread-management)
6. [Synchronization Strategy](#synchronization-strategy)
7. [Compilation & Usage](#compilation--usage)

---

## Project Overview

The Dining Philosophers Problem simulates philosophers sitting at a round table who alternate between thinking, eating, and sleeping. Each philosopher needs **two forks** to eat, but there's only one fork between each pair of philosophers.

**Key Challenges:**
- **Deadlock prevention**: Ensuring philosophers don't wait indefinitely
- **Starvation prevention**: Ensuring every philosopher gets a chance to eat
- **Thread synchronization**: Managing shared resources (forks) safely
- **Death detection**: Monitoring if any philosopher hasn't eaten within the time limit

---

## Data Structures

The program uses three main structures:

### `t_params` - Global Parameters

Holds program-wide configuration (singleton):

```c
typedef struct s_params
{
    int             num;               // Number of philosophers
    int             time_to_die;       // Time (ms) before a philosopher dies if not eating
    int             time_to_eat;       // Time (ms) required to eat
    int             time_to_sleep;     // Time (ms) required to sleep
    int             meal_max;          // Maximum meals per philosopher (-1 if unlimited)
    long            start_time;        // Program start timestamp
    pthread_mutex_t console_mutex;     // Protects console output
    int             is_dead;           // Death flag (1 = simulation ended)
    pthread_mutex_t m_is_dead;         // Protects is_dead flag
    pthread_t       death_thread;      // Death monitor thread handle
} t_params;
```

### `t_fork` - Fork Structure

Represents a single fork with synchronization:

```c
typedef struct s_fork
{
    int             used;              // 0 = available, 1 = in use
    pthread_mutex_t lock;              // Protects fork state
} t_fork;
```

### `t_phil` - Philosopher Structure

Represents an individual philosopher:

```c
typedef struct s_phil
{
    pthread_t       thread;            // Thread handle
    int             pos;               // Philosopher position (0-indexed)
    long            last_meal;         // Timestamp of last meal (relative to start_time)
    pthread_mutex_t m_last_meal;       // Protects last_meal
    int             meal_count;        // Number of meals consumed
    t_fork          *r_fork;           // Pointer to right fork
    int             r_taken;           // Right fork taken by this philosopher
    t_fork          *l_fork;           // Pointer to left fork
    int             l_taken;           // Left fork taken by this philosopher
    t_params        *params;           // Pointer to shared parameters
} t_phil;
```

### Memory Layout

```
main() declares:
├── t_params  params;        // Single instance (global config)
├── t_fork   *forks;         // Array of N forks (heap-allocated)
└── t_phil   *philos;        // Array of N philosophers (heap-allocated)
```

---

## Program Flow

### 1. `main()` - Entry Point

```
Parse arguments
    ↓
init_params()         // Initialize global parameters
    ↓
create_philos()       // Allocate philosophers and forks
    ↓
create_threads()      // Start philosopher and monitor threads
    ↓
wait_threads()        // Wait for all philosopher threads to complete
    ↓
pthread_join()        // Wait for death monitor thread
    ↓
free_all()            // Free memory and destroy mutexes
```

---

## Implementation Details

### `init_params()` - Initialize Global Parameters

**Purpose**: Parse command-line arguments and initialize the `t_params` structure.

**Steps:**
1. **Validate argument count**:
   - Must have at least 5 arguments (program name + 4 required params)
   - Print usage if insufficient arguments

2. **Parse arguments** (convert strings to integers using `ft_atoi`):
   - `argv[1]` → `num` (number of philosophers)
   - `argv[2]` → `time_to_die` (ms)
   - `argv[3]` → `time_to_eat` (ms)
   - `argv[4]` → `time_to_sleep` (ms)
   - `argv[5]` → `meal_max` (optional, set to `-1` if not provided)

3. **Validate inputs**:
   - `num` must be `> 0`
   - All time values must be `>= 0`
   - If `meal_max` is provided, it must be `>= 0`
   - If validation fails, return `0` (failure)

4. **Initialize mutexes**:
   - `console_mutex` → Serializes console output
   - `m_is_dead` → Protects death flag

5. **Set initial state**:
   - `is_dead = 0`
   - `start_time` will be set when threads start

**Example:**
```bash
./philo 5 800 200 200 7
# 5 philosophers, die after 800ms without eating,
# eating takes 200ms, sleeping takes 200ms,
# stop after each philosopher eats 7 times
```

**Location**: init.c:55-81

---

### `create_philos()` - Allocate and Initialize

**Purpose**: Dynamically allocate arrays for philosophers and forks, then initialize each philosopher.

**Steps:**

1. **Allocate memory**:
   ```c
   *philos = malloc(sizeof(t_phil) * params->num);
   *forks = malloc(sizeof(t_fork) * params->num);
   ```

2. **Error handling**:
   - If `*philos` allocation fails → return `0`
   - If `*forks` allocation fails → free `*philos` and return `0`

3. **Initialize each philosopher**:
   ```c
   for (i = 0; i < params->num; i++)
       init_philo(&(*philos)[i], forks, params, i);
   ```

**Location**: init.c:33-53

---

### `init_philo()` - Initialize Individual Philosopher

**Purpose**: Set up a philosopher's initial state and assign forks.

**Parameters:**
- `phil` → Philosopher to initialize
- `forks` → Array of all forks
- `params` → Pointer to global parameters
- `i` → Philosopher's position/ID

**Steps:**

1. **Assign basic properties**:
   ```c
   phil->params = params;
   phil->pos = i;
   phil->last_meal = 0;
   phil->meal_count = 0;
   phil->r_taken = 0;
   phil->l_taken = 0;
   ```

2. **Assign forks** (circular assignment):
   ```c
   phil->r_fork = &((*forks)[i]);           // Fork at own position (right)
   if (i == params->num - 1)
       phil->l_fork = &((*forks)[0]);       // Last philosopher wraps to fork 0 (left)
   else
       phil->l_fork = &((*forks)[i + 1]);   // Next fork (left)
   ```

   **Visual representation** (5 philosophers):
   ```
         Fork 0
        /      \
    Phil 0    Phil 1
        \      /
         Fork 1
        /      \
    Phil 4    Phil 2
        \      /
         Fork 4---Fork 2
              |
           Phil 3
              |
           Fork 3
   ```

3. **Initialize mutexes and fork state**:
   ```c
   phil->l_fork->used = 0;
   pthread_mutex_init(&(phil->m_last_meal), NULL);
   pthread_mutex_init(&(phil->l_fork->lock), NULL);
   ```

   **Note**: Each philosopher initializes their left fork's mutex, avoiding double initialization.

**Location**: init.c:15-31

---

## Thread Management

### `create_threads()` - Launch All Threads

**Purpose**: Start philosopher threads and a death monitor thread.

**Steps:**

1. **Record start time**:
   ```c
   params->start_time = get_timestamp();  // Milliseconds since epoch (1970)
   ```

2. **Create philosopher threads**:
   ```c
   for (i = 0; i < params->num; i++)
       pthread_create(&((*philos)[i].thread), NULL, philo_life, &((*philos)[i]));
   ```
   Each thread executes the `philo_life` routine.

3. **Create death monitor thread**:
   ```c
   pthread_create(&(params->death_thread), NULL, check_philos_death, philos);
   ```
   Single thread monitors all philosophers for death or completion.

**Location**: threads.c:15-32

---

### `philo_life()` - Philosopher Thread Routine

**Purpose**: Main loop for each philosopher's actions.

**Parameters:**
- `arg` → `void*` pointer to `t_phil` (must be cast)

**Execution Flow:**

```c
t_phil *phil = (t_phil *)arg;  // Cast to access philosopher data

// Stagger odd philosophers to prevent initial deadlock
if (phil->pos % 2 != 0)
    ft_usleep(phil->params->time_to_eat);

while (!is_dead(phil) && (phil->meal_count < phil->params->meal_max
        || phil->params->meal_max <= 0))
{
    // 1. Try to take left fork
    take_fork('l', phil);

    // 2. If left fork acquired, try right fork
    if (phil->l_taken)
        take_fork('r', phil);

    // 3. If both forks acquired, eat
    if (phil->r_taken && phil->l_taken)
    {
        write_state("is eating", phil);
        ft_usleep(phil->params->time_to_eat);

        // Update meal statistics
        phil->meal_count++;
        pthread_mutex_lock(&(phil->m_last_meal));
        phil->last_meal = get_timestamp() - phil->params->start_time;
        pthread_mutex_unlock(&(phil->m_last_meal));

        // 4. Release forks and sleep
        release_forks_and_sleep(phil);
    }
    // Note: If forks not acquired, loop continues (implicit release via take_fork logic)
}

return (NULL);
```

**Key Design Choices:**

- **Odd philosophers sleep initially**: Prevents all philosophers from grabbing their left fork simultaneously (initial deadlock)
- **Sequential fork acquisition**: Always try left fork first, then right
- **No explicit release on failure**: The `take_fork` function doesn't hold the mutex if acquisition fails
- **Atomic meal time update**: Protected by `m_last_meal` mutex for accurate death detection

**Location**: threads.c:58-84

---

### `take_fork()` - Acquire Fork

**Purpose**: Attempt to acquire a fork (left or right).

**Parameters:**
- `fork_name` → `'l'` or `'r'`
- `phil` → Philosopher attempting to take fork

**Logic:**

```c
int *taken;
t_fork *fork;

// Check if simulation ended
if (!is_dead(phil))
{
    // Select correct fork based on side
    taken = &(phil->r_taken);
    fork = phil->r_fork;
    if (fork_name == 'l')
    {
        taken = &(phil->l_taken);
        fork = phil->l_fork;
    }

    // Try to acquire fork atomically
    pthread_mutex_lock(&(fork->lock));
    if (!(*taken) && !fork->used)  // Check both philosopher's flag and fork's state
    {
        *taken = 1;                // Mark as taken by this philosopher
        fork->used = 1;            // Mark fork as in use
        pthread_mutex_unlock(&(fork->lock));
        write_state("has taken a fork", phil);
    }
    else
    {
        pthread_mutex_unlock(&(fork->lock));  // Release without taking
    }
}
```

**Important**: This function always releases the mutex, whether successful or not. It never blocks waiting for a fork.

**Location**: forks.c:15-40

---

### `release_fork()` - Release Fork

**Purpose**: Release a previously acquired fork.

**Parameters:**
- `fork_name` → `'l'` or `'r'`
- `phil` → Philosopher releasing fork

**Logic:**

```c
int *taken;
t_fork *fork;

// Select correct fork
taken = &(phil->r_taken);
fork = phil->r_fork;
if (fork_name == 'l')
{
    taken = &(phil->l_taken);
    fork = phil->l_fork;
}

// Release fork atomically
pthread_mutex_lock(&(fork->lock));
*taken = 0;       // Clear philosopher's flag
fork->used = 0;   // Mark fork as available
pthread_mutex_unlock(&(fork->lock));
```

**Location**: forks.c:42-58

---

### `release_forks_and_sleep()` - Release Both Forks and Sleep

**Purpose**: Combined operation to release both forks, announce sleep state, and sleep.

**Execution:**

```c
release_fork('r', phil);
release_fork('l', phil);
write_state("is sleeping", phil);
ft_usleep(phil->params->time_to_sleep);
```

**Note**: After sleeping, the philosopher implicitly thinks (no explicit "is thinking" state unless they fail to acquire forks).

**Location**: forks.c:60-66

---

### `check_philos_death()` - Death Monitor Thread

**Purpose**: Continuously monitor all philosophers for starvation or meal completion.

**Parameters:**
- `arg` → `void*` pointer to philosopher array

**Execution Flow:**

```c
t_phil **philos = (t_phil **)arg;
t_params *params = philos[0]->params;

while (1)
{
    cur_time = get_timestamp() - params->start_time;

    // Check if all philosophers reached meal limit
    if (check_all_meals_complete(philos, params))
    {
        pthread_mutex_lock(&(params->m_is_dead));
        params->is_dead = 1;  // Signal graceful shutdown
        pthread_mutex_unlock(&(params->m_is_dead));
        return (NULL);
    }

    // Check for any deaths
    if (check_all_deaths(philos, params, cur_time))
        return (NULL);  // Death detected, exit monitor

    ft_usleep(1);  // Small delay to reduce CPU usage
}
```

**Key Behavior**:
- Checks **all philosophers every iteration** (not round-robin)
- Exits immediately on first death
- Also handles graceful shutdown when meal limit reached

**Location**: death.c:79-101

---

### `check_philo_death()` - Check Individual Philosopher

**Purpose**: Check if a specific philosopher has starved.

**Parameters:**
- `phil` → Philosopher to check
- `cur_time` → Current elapsed time

**Logic:**

```c
int dead = 0;
int last_meal;

// Get time since last meal (thread-safe)
pthread_mutex_lock(&(phil->m_last_meal));
last_meal = cur_time - phil->last_meal;
pthread_mutex_unlock(&(phil->m_last_meal));

// Check if philosopher has starved
if (last_meal > phil->params->time_to_die)
{
    // Critical section: announce death
    pthread_mutex_lock(&(phil->params->console_mutex));
    pthread_mutex_lock(&(phil->params->m_is_dead));

    phil->params->is_dead = 1;  // Signal death to all threads

    pthread_mutex_unlock(&(phil->params->m_is_dead));

    printf("%09ld %d died\n", cur_time, phil->pos + 1);

    pthread_mutex_unlock(&(phil->params->console_mutex));

    dead = 1;
}

return (dead);
```

**Why lock both mutexes?**
1. `console_mutex` → Ensures death message prints atomically without interleaving
2. `m_is_dead` → Prevents race condition when setting death flag
3. Locking order: always `console_mutex` then `m_is_dead` to prevent deadlock

**Location**: death.c:25-45

---

### `check_all_meals_complete()` - Check Meal Completion

**Purpose**: Check if all philosophers have reached the meal limit.

**Logic:**

```c
if (params->meal_max <= 0)
    return (0);  // No meal limit set

int completed_count = 0;
for (i = 0; i < params->num; i++)
{
    if ((*philos)[i].meal_count >= params->meal_max)
        completed_count++;
}

return (completed_count == params->num);  // All done?
```

**Location**: death.c:47-63

---

### `check_all_deaths()` - Check All Philosophers for Death

**Purpose**: Iterate through all philosophers and check each for starvation.

**Logic:**

```c
int cur = 0;
while (cur < params->num)
{
    if (check_philo_death(&(*philos)[cur], cur_time))
        return (1);  // Death detected
    cur++;
}
return (0);  // All alive
```

**Location**: death.c:65-77

---

### `wait_threads()` - Wait for Completion

**Purpose**: Wait for all philosopher threads to finish execution.

**Behavior:**

1. **Normal completion** (max meals reached):
   - Death monitor sets `is_dead = 1`
   - All philosophers exit their loops
   - Threads terminate naturally

2. **Premature termination** (death detected):
   - `check_philo_death` sets `is_dead = 1`
   - All `philo_life` loops see `!is_dead(phil)` become false
   - All philosopher threads exit their loops

**Implementation:**
```c
int cur = 0;
int return_code = 1;

while (cur < params->num)
{
    if (pthread_join((*philos)[cur].thread, NULL))
        return_code = 0;  // Join failed
    cur++;
}

return (return_code);
```

**Note**: This only waits for philosopher threads. The death monitor thread is joined separately in `main()`.

**Location**: threads.c:34-48

---

### `stop_threads()` - Emergency Stop

**Purpose**: Set death flag to stop all threads (called on thread creation failure).

**Logic:**

```c
pthread_mutex_lock(&(phil->params->m_is_dead));
phil->params->is_dead = 1;
pthread_mutex_unlock(&(phil->params->m_is_dead));
return (EXIT_FAILURE);
```

**Location**: threads.c:50-56

---

### `free_all()` - Cleanup

**Purpose**: Destroy all mutexes and free allocated memory.

**Steps:**

1. **Destroy philosopher mutexes**:
   ```c
   for (i = 0; i < params->num; i++)
       pthread_mutex_destroy(&(philos[i].m_last_meal));
   ```

2. **Destroy fork mutexes**:
   ```c
   for (i = 0; i < params->num; i++)
       pthread_mutex_destroy(&(forks[i].lock));
   ```

3. **Destroy global mutexes**:
   ```c
   pthread_mutex_destroy(&(params->console_mutex));
   pthread_mutex_destroy(&(params->m_is_dead));
   ```

4. **Free memory**:
   ```c
   free(philos);
   free(forks);
   ```

**Location**: main.c:15-36

---

## Synchronization Strategy

### Mutexes Used

| Mutex | Protects | Scope |
|-------|----------|-------|
| `console_mutex` | `printf()` calls | Global (shared by all philosophers) |
| `m_is_dead` | `is_dead` flag | Global (shared by all threads) |
| `m_last_meal` | `last_meal` timestamp | Per-philosopher |
| `fork->lock` | Fork state (`used`) | Per-fork |

### Deadlock Prevention

1. **Staggered start**: Odd-numbered philosophers sleep initially (`ft_usleep(time_to_eat)`)
2. **Non-blocking fork acquisition**: `take_fork` never blocks - it tries once and releases mutex
3. **Sequential acquisition**: Always try left fork first, then right (if left succeeded)
4. **Death flag check**: Threads exit when `is_dead` is set, preventing infinite waiting

### Race Condition Prevention

1. **Atomic fork operations**: Mutex protects both `used` flag and philosopher's `taken` flags
2. **Protected meal time updates**: `m_last_meal` mutex ensures accurate starvation detection
3. **Serialized console output**: `console_mutex` prevents message interleaving
4. **Protected death flag**: `m_is_dead` mutex ensures all threads see consistent state

### Starvation Prevention

1. **Round-robin monitoring**: Death checker iterates through all philosophers
2. **Precise timing**: `ft_usleep` uses busy-waiting with small intervals for accuracy
3. **Immediate death detection**: Monitor checks every 1ms

---

## Utility Functions

### `get_timestamp()` - Get Current Time

**Purpose**: Get current time in milliseconds since epoch.

**Implementation**:
```c
struct timeval tv;
gettimeofday(&tv, NULL);
return (tv.tv_sec * 1000 + tv.tv_usec / 1000);
```

**Location**: utils.c:30-36

---

### `ft_usleep()` - Precise Sleep

**Purpose**: Sleep for a specified duration with higher precision than `usleep`.

**Implementation**:
```c
long int start_time = get_timestamp();

while ((get_timestamp() - start_time) < time_in_ms)
    usleep(100);  // Sleep in small increments
```

**Why not just `usleep(time_in_ms * 1000)`?**
- System `usleep` can be imprecise for longer durations
- Busy-waiting in small increments provides better accuracy

**Location**: utils.c:38-45

---

### `write_state()` - Print Philosopher State

**Purpose**: Thread-safe console output with timestamp.

**Implementation**:
```c
long cur_time = get_timestamp() - phil->params->start_time;

pthread_mutex_lock(&(phil->params->console_mutex));
if (!is_dead(phil))  // Don't print if simulation ended
{
    printf("%09ld %d %s\n", cur_time, phil->pos + 1, str);
}
pthread_mutex_unlock(&(phil->params->console_mutex));
```

**Format**: `[timestamp] [philosopher_id] [action]`
- Timestamp is zero-padded to 9 digits
- Philosopher ID is 1-indexed (display only)

**Location**: utils.c:15-28

---

### `is_dead()` - Check Death Flag

**Purpose**: Thread-safe check of death flag.

**Implementation**:
```c
pthread_mutex_lock(&(phil->params->m_is_dead));
int alive = phil->params->is_dead;
pthread_mutex_unlock(&(phil->params->m_is_dead));
return (alive);
```

**Location**: death.c:15-23

---

## Compilation & Usage

### Compilation

```bash
make
```

### Usage

```bash
./philo number_of_philosophers time_to_die time_to_eat time_to_sleep [number_of_times_each_philosopher_must_eat]
```

**Arguments:**
1. `number_of_philosophers` → Number of philosophers (and forks)
2. `time_to_die` → Milliseconds before a philosopher dies without eating
3. `time_to_eat` → Milliseconds required to eat
4. `time_to_sleep` → Milliseconds required to sleep
5. `[number_of_times_each_philosopher_must_eat]` → **Optional**: Stop simulation after each philosopher eats this many times

**Examples:**

```bash
# 5 philosophers, die after 800ms, eat in 200ms, sleep 200ms
./philo 5 800 200 200

# Same as above, but stop after each philosopher eats 7 times
./philo 5 800 200 200 7

# No philosopher should die (eat time + sleep time < time to die)
./philo 4 410 200 200

# Death scenario (not enough time to eat)
./philo 4 310 200 200
```

---

## Expected Output

```
000000000 1 has taken a fork
000000000 1 has taken a fork
000000000 1 is eating
000000000 3 has taken a fork
000000000 3 has taken a fork
000000000 3 is eating
000000200 1 is sleeping
000000200 3 is sleeping
000000200 2 has taken a fork
000000200 2 has taken a fork
000000200 2 is eating
...
```

**Format:** `[timestamp_ms] [philosopher_id] [action]`

**Actions:**
- `has taken a fork`
- `is eating`
- `is sleeping`
- `died`

**Note**: Timestamp is zero-padded to 9 digits for consistent formatting.

---

## Key Takeaways

1. **Threading complexity**: Managing multiple threads requires careful synchronization
2. **Mutex granularity**: Fine-grained mutexes (per-fork, per-philosopher) enable better concurrency
3. **Deadlock avoidance**: Asymmetric behavior (staggered start) + non-blocking acquisition prevents circular waiting
4. **Dual-flag system**: Each fork has both `used` (global state) and `taken` (per-philosopher state) for precise tracking
5. **Graceful shutdown**: Death flag propagates to all threads for clean termination
6. **Precise timing**: Custom `ft_usleep` provides accurate timing for simulation
7. **Complete monitoring**: Death checker examines all philosophers every iteration, not just one

---

## Additional Resources

- [POSIX Threads (pthreads)](https://man7.org/linux/man-pages/man7/pthreads.7.html)
- [pthread_create(3)](https://man7.org/linux/man-pages/man3/pthread_create.3.html)
- [pthread_mutex_lock(3)](https://man7.org/linux/man-pages/man3/pthread_mutex_lock.3p.html)
- [Dining Philosophers Problem](https://en.wikipedia.org/wiki/Dining_philosophers_problem)

---

**Author**: dibsejra
**Project**: 42 School - Philosophers
**Last Updated**: January 2025
