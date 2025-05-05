/* ************************************************************************** */
/*                                                                            */
/*                                                        :::      ::::::::   */
/*   ft_printf.c                                        :+:      :+:    :+:   */
/*                                                    +:+ +:+         +:+     */
/*   By: dibsejra <dibsejra@student.42lausanne.c    +#+  +:+       +#+        */
/*                                                +#+#+#+#+#+   +#+           */
/*   Created: 2024/10/17 14:17:21 by dibsejra          #+#    #+#             */
/*   Updated: 2024/10/19 21:04:47 by dibsejra         ###   ########.fr       */
/*                                                                            */
/* ************************************************************************** */

#include "ft_printf.h"

static int	check_format(char format, va_list args)
{
	int	count;

	count = 0;
	if (format == 'd' || format == 'i')
		count = count + ft_print_nbr(va_arg(args, int));
	else if (format == 's')
		count = count + ft_print_str(va_arg(args, char *));
	else if (format == 'c')
		count = count + ft_print_carac((char)va_arg(args, int));
	else if (format == 'u')
		count = count + ft_print_uns_nbr(va_arg(args, unsigned int));
	else if (format == 'x' || format == 'X')
		count = count + ft_print_hex(va_arg(args, unsigned int), format);
	else if (format == 'p')
		count = count + ft_print_ptr(va_arg(args, void *));
	else if (format == '%')
		count = count + ft_print_carac('%');
	else
		count = count + ft_print_carac(format);
	return (count);
}

int	ft_printf(const char *format, ...)
{
	va_list	args;
	int		i;
	int		count;

	va_start(args, format);
	i = 0;
	count = 0;
	while (format[i] != '\0')
	{
		if (format[i] == '%')
		{
			i++;
			count = count + check_format(format[i], args);
		}
		else
			count = count + ft_print_carac(format[i]);
		i++;
	}
	va_end(args);
	return (count);
}
