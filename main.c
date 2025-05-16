/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   main.c                                             :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42.fr>          +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2025/05/05 22:16:34 by dibsejra          #+#    #+#             */
/*   Updated: 2025/05/16 16:13:06 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "philosopher.h"

int	free_all(t_phil *philos, t_fork *forks, t_params *params, int exit_code)
{
	int	i;

	i = 0;
	while (i < params->num)
	{
		pthread_mutex_destroy(&(philos[i].m_last_meal));
		i++;
	}
	i = 0;
	while (i < params->num)
	{
		pthread_mutex_destroy(&(forks[i].lock));
		i++;
	}
	pthread_mutex_destroy(&(params->console_mutex));
	pthread_mutex_destroy(&(params->m_is_dead));
	free(philos);
	free(forks);
	return (exit_code);
}

int	main(int argc, char **argv)
{
	t_params	params;
	t_phil		*philos;
	t_fork		*forks;
	int			return_code;

	return_code = EXIT_SUCCESS;
	if (!init_params(&params, argc, argv))
		return (EXIT_FAILURE);
	if (!create_philos(&philos, &forks, &params))
		return (EXIT_FAILURE);
	if (!create_threads(&philos, &params))
		return_code = stop_threads(&philos[0]);
	if (!wait_threads(&philos, &params))
	{
		pthread_join(params.death_thread, NULL);
		return (free_all(philos, forks, &params, EXIT_FAILURE));
	}
	pthread_join(params.death_thread, NULL);
	return (free_all(philos, forks, &params, return_code));
}
