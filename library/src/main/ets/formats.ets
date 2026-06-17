// Format constants and formatter functions for qs-arkts
// RFC 1738: spaces encoded as '+'
// RFC 3986: spaces encoded as '%20'

const PERCENT_TWENTIES: RegExp = /%20/g;

export const RFC1738: string = 'RFC1738';
export const RFC3986: string = 'RFC3986';
export const DEFAULT_FORMAT: string = RFC3986;

const formatter_RFC1738: (value: string) => string = (value: string): string => {
  return value.replace(PERCENT_TWENTIES, '+');
};

const formatter_RFC3986: (value: string) => string = (value: string): string => {
  return String(value);
};

export const formatters: Record<string, (value: string) => string> = {
  'RFC1738': formatter_RFC1738,
  'RFC3986': formatter_RFC3986
};
