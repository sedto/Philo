/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   ft_print_ptr.c                                     :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2024/10/19 19:23:07 by dibsejra          #+#    #+#             */
/*   Updated: 2024/10/19 20:27:30 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "ft_printf.h"

int	ft_print_ptr(void *ptr)
{
	int	count;

	count = 0;
	write(1, "0x", 2);
	count = 2;
	if (ptr == NULL)
	{
		write (1, "0", 1);
		count++;
	}
	else
	{
		count = count + ft_print_hex ((unsigned long)ptr, 'x');
	}
	return (count);
}
