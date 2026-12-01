# Philosophers

*42 Lausanne project, written in C with POSIX threads and mutexes. The program is `philo`.*

![Five philosophers around a table, with one fork between each of them](docs/hero.jpg)

## In short

**The project.** Philosophers sit around a table and eat, then sleep, then try to eat again. There is only one fork between two neighbours, and you need two to eat. A philosopher who goes too long without a meal dies. This is the classic [dining philosophers problem](https://en.wikipedia.org/wiki/Dining_philosophers_problem).

**What I built.** One thread per philosopher, one mutex per fork, and a monitor thread that watches for a death or for the end of the meals.

**What I learned.**

| Topic | In practice |
|---|---|
| Threads | creating them, joining them, and accepting that their order is never guaranteed |
| Mutexes | protecting forks, shared flags and the terminal output |
| Deadlocks and starvation | how they appear when everyone grabs a resource at the same time |
| Timing | measuring in milliseconds, and why one long `usleep` isn't precise enough |

---

## How it works

![Philosopher threads, forks, monitor thread and shared mutexes](docs/architecture.svg)

A fork is a `used` flag with its own mutex. A philosopher locks it, takes it if it is free, and unlocks it right away.

Each philosopher thread then repeats:

1. take the left fork, then the right one;
2. eat for `time_to_eat`;
3. put both forks back;
4. sleep for `time_to_sleep`.

Every other philosopher waits a moment before starting, so that they don't all reach for the forks at once.

The monitor thread checks about every millisecond. It stops the simulation when a philosopher has gone too long without eating, or when everyone has had the requested number of meals.

### What is protected, and by what

| Mutex | What it protects |
|---|---|
| one per fork | whether the fork is in use |
| one per philosopher | the time of the last meal |
| death flag | the signal that stops every thread |
| console | one message at a time, and nothing after `died` |

### Precise waiting

`usleep` may sleep longer than asked. `ft_usleep` sleeps in steps of 100 µs and checks the clock after each step.

---

## Try it

```bash
make
./philo number_of_philosophers time_to_die time_to_eat time_to_sleep [number_of_meals]
```

All times are in milliseconds.

| Command | What you see |
|---|---|
| `./philo 5 800 200 200 7` | everyone eats 7 times, then the program stops |
| `./philo 4 410 200 200` | a tight timing, runs until you press Ctrl-C |
| `./philo 4 310 200 100` | not enough time: a philosopher dies |
| `./philo 1 800 200 200` | one philosopher, one fork: they can't eat |

A real run of `./philo 4 410 200 200 2` starts like this (time in ms, philosopher, action):

```text
000000000 1 has taken a fork
000000000 1 has taken a fork
000000000 1 is eating
000000000 3 has taken a fork
000000000 3 has taken a fork
000000000 3 is eating
000000200 1 is sleeping
000000200 4 has taken a fork
000000200 3 is sleeping
000000200 2 has taken a fork
000000200 2 has taken a fork
000000200 2 is eating
```

---

## Project layout

| File | Role |
|---|---|
| `main.c` | entry point and cleanup |
| `init.c` | reads the arguments, creates philosophers and forks |
| `threads.c` | creates and joins the threads, philosopher routine |
| `forks.c` | taking and releasing forks |
| `death.c` | the monitor thread |
| `utils.c` | clock, waiting, output |

---

*More of my 42 projects: [Minishell](https://github.com/sedto/Minishell) · [Push Swap](https://github.com/sedto/PushSwap) · [So Long](https://github.com/sedto/So_Long) · [C++98 modules](https://github.com/sedto/CPP-98) · [NetPractice](https://github.com/sedto/NetPratice)*
