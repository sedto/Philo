/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   death.c                                            :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42.fr>          +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2025/05/08 23:32:06 by dibsejra          #+#    #+#             */
/*   Updated: 2025/05/16 16:20:29 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "philosopher.h"

int	is_dead(t_phil *phil)
{
	int	alive;

	pthread_mutex_lock(&(phil->params->m_is_dead));
	alive = phil->params->is_dead;
	pthread_mutex_unlock(&(phil->params->m_is_dead));
	return (alive);
}

int	check_philo_death(t_phil *phil, long cur_time)
{
	int	dead;
	int	last_meal;

	dead = 0;
	pthread_mutex_lock(&(phil->m_last_meal));
	last_meal = cur_time - phil->last_meal;
	pthread_mutex_unlock(&(phil->m_last_meal));
	if (last_meal > phil->params->time_to_die)
	{
		pthread_mutex_lock(&(phil->params->console_mutex));
		pthread_mutex_lock(&(phil->params->m_is_dead));
		phil->params->is_dead = 1;
		pthread_mutex_unlock(&(phil->params->m_is_dead));
		printf("%09ld %d died\n", cur_time, phil->pos + 1);
		pthread_mutex_unlock(&(phil->params->console_mutex));
		dead = 1;
	}
	return (dead);
}

int	check_all_meals_complete(t_phil **philos, t_params *params)
{
	int	i;
	int	completed_count;

	if (params->meal_max <= 0)
		return (0);
	i = 0;
	completed_count = 0;
	while (i < params->num)
	{
		if ((*philos)[i].meal_count >= params->meal_max)
			completed_count++;
		i++;
	}
	return (completed_count == params->num);
}

int	check_all_deaths(t_phil **philos, t_params *params, long cur_time)
{
	int	cur;

	cur = 0;
	while (cur < params->num)
	{
		if (check_philo_death(&(*philos)[cur], cur_time))
			return (1);
		cur++;
	}
	return (0);
}

void	*check_philos_death(void *arg)
{
	t_params	*params;
	t_phil		**philos;
	long		cur_time;

	philos = (t_phil **)arg;
	params = philos[0]->params;
	while (1)
	{
		cur_time = get_timestamp() - params->start_time;
		if (check_all_meals_complete(philos, params))
		{
			pthread_mutex_lock(&(params->m_is_dead));
			params->is_dead = 1;
			pthread_mutex_unlock(&(params->m_is_dead));
			return (NULL);
		}
		if (check_all_deaths(philos, params, cur_time))
			return (NULL);
		ft_usleep(1);
	}
}
