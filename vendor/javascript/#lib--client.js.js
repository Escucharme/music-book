// #lib/client.js@0.16.2 downloaded from https://ga.jspm.io/npm:@mapbox/mapbox-sdk@0.16.2/lib/browser/browser-client.js

import{d as e,a as r}from"../../_/eXw1oJLX.js";import{d as t,a as n}from"../../_/CS6ReHEK.js";import"@mapbox/parse-mapbox-token";import"xtend";import"eventemitter3";var o={},s=false;function a(){if(s)return o;s=true;function e(e){var r=e.indexOf(":");var t=e.substring(0,r).trim().toLowerCase();var n=e.substring(r+1).trim();return{name:t,value:n}}
/**
   * Parse raw headers into an object with lowercase properties.
   * Does not fully parse headings into more complete data structure,
   * as larger libraries might do. Also does not deal with duplicate
   * headers because Node doesn't seem to deal with those well, so
   * we shouldn't let the browser either, for consistency.
   *
   * @param {string} raw
   * @returns {Object}
   */function r(r){var t={};if(!r)return t;r.trim().split(/[\r|\n]+/).forEach((function(r){var n=e(r);t[n.name]=n.value}));return t}o=r;return o}var u={},i=false;function f(){if(i)return u;i=true;var n=e();var o=r();var s=t();var f=a();var c={};function d(e){var r=c[e.id];if(r){r.abort();delete c[e.id]}}function p(e,r){return new n(e,{body:r.response,headers:f(r.getAllResponseHeaders()),statusCode:r.status})}function v(e){var r=e.total;var t=e.loaded;var n=100*t/r;return{total:r,transferred:t,percent:n}}function l(e,r){return new Promise((function(t,n){r.onprogress=function(r){e.emitter.emit(s.EVENT_PROGRESS_DOWNLOAD,v(r))};var a=e.file;a&&(r.upload.onprogress=function(r){e.emitter.emit(s.EVENT_PROGRESS_UPLOAD,v(r))});r.onerror=function(e){n(e)};r.onabort=function(){var r=new o({request:e,type:s.ERROR_REQUEST_ABORTED});n(r)};r.onload=function(){delete c[e.id];if(r.status<200||r.status>=400){var s=new o({request:e,body:r.response,statusCode:r.status});n(s)}else t(r)};var u=e.body;typeof u==="string"?r.send(u):u?r.send(JSON.stringify(u)):a?r.send(a):r.send();c[e.id]=r})).then((function(r){return p(e,r)}))}function m(e,r){var t=e.url(r);var n=new window.XMLHttpRequest;n.open(e.method,t);Object.keys(e.headers).forEach((function(r){n.setRequestHeader(r,e.headers[r])}));return n}function b(e){return Promise.resolve().then((function(){var r=m(e,e.client.accessToken);return l(e,r)}))}u={browserAbort:d,sendRequestXhr:l,browserSend:b,createRequestXhr:m};return u}var c={},d=false;function p(){if(d)return c;d=true;var e=f();var r=n();function t(e){r.call(this,e)}t.prototype=Object.create(r.prototype);t.prototype.constructor=t;t.prototype.sendRequest=e.browserSend;t.prototype.abortRequest=e.browserAbort;
/**
   * Create a client for the browser.
   *
   * @param {Object} options
   * @param {string} options.accessToken
   * @param {string} [options.origin]
   * @returns {MapiClient}
   */function o(e){return new t(e)}c=o;return c}export{p as dew};

